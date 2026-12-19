import Foundation
internal import CoreData

/// Sincroniza Core Data con Firestore usando la API REST (ver FirestoreClient).
///
/// - Automático: cada vez que se guarda algo en Core Data, los registros nuevos o editados se
///   envían con PATCH y los eliminados con DELETE.
/// - Manual: `subirTodo()` deja la nube igual que este dispositivo y `descargarTodo()` trae
///   desde la nube lo que falte (se usan desde el botón de nube del Dashboard).
///
/// Colecciones en Firestore: planes, socios, suscripciones, pagos y asistencias.
/// El administrador (usuario y hash de contraseña) NO se envía a la nube.
final class SyncService: NSObject {

    static let shared = SyncService()

    struct Resumen {
        var subidos = 0
        var eliminados = 0
        var creados = 0
        var actualizados = 0
        var omitidos = 0
    }

    private struct DocumentoLocal {
        let coleccion: String
        let id: String
        let campos: [String: Any]
    }

    private enum Operacion {
        case guardar(DocumentoLocal)
        case eliminar(coleccion: String, id: String)
    }

    /// Orden importante: primero los "padres" y luego los que dependen de ellos.
    private static let colecciones = ["planes", "socios", "suscripciones", "pagos", "asistencias"]

    private var cola: [Operacion] = []
    private var fallidas: [Operacion] = []
    private var procesando = false
    private var eliminacionesPendientes: [(coleccion: String, id: String)] = []
    private var aplicandoDescarga = false

    // MARK: - Arranque

    /// Se llama una vez al abrir la app (AppDelegate).
    func iniciar() {
        guard FirebaseConfig.estaConfigurado else {
            print("[Sync] No se encontró GoogleService-Info.plist: la sincronización con Firebase está desactivada.")
            return
        }
        NotificationCenter.default.addObserver(self, selector: #selector(contextoVaAGuardar(_:)),
                                               name: .NSManagedObjectContextWillSave, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(contextoGuardado(_:)),
                                               name: .NSManagedObjectContextDidSave, object: nil)
        print("[Sync] Firebase listo (proyecto \(FirebaseConfig.proyectoId ?? "?")).")
    }

    // MARK: - Sincronización automática

    /// Antes de guardar se anota qué objetos se van a eliminar (después ya no se pueden leer).
    @objc private func contextoVaAGuardar(_ notificacion: Notification) {
        guard !aplicandoDescarga,
              let contexto = notificacion.object as? NSManagedObjectContext, contexto === DataStore.context else { return }
        eliminacionesPendientes = contexto.deletedObjects.compactMap { objeto -> (coleccion: String, id: String)? in
            guard let documento = Self.documento(de: objeto) else { return nil }
            return (coleccion: documento.coleccion, id: documento.id)
        }
    }

    /// Después de guardar se envían los cambios a Firestore.
    @objc private func contextoGuardado(_ notificacion: Notification) {
        guard !aplicandoDescarga,
              let contexto = notificacion.object as? NSManagedObjectContext, contexto === DataStore.context else { return }
        let info = notificacion.userInfo ?? [:]
        let insertados = (info[NSInsertedObjectsKey] as? Set<NSManagedObject>) ?? []
        let actualizados = (info[NSUpdatedObjectsKey] as? Set<NSManagedObject>) ?? []

        for objeto in insertados.union(actualizados) {
            if let documento = Self.documento(de: objeto) {
                cola.append(.guardar(documento))
            }
        }
        for eliminado in eliminacionesPendientes {
            cola.append(.eliminar(coleccion: eliminado.coleccion, id: eliminado.id))
        }
        eliminacionesPendientes = []
        procesarCola()
    }

    private func procesarCola() {
        guard !procesando, FirebaseConfig.estaConfigurado else { return }
        // Lo que falló la vez anterior (por ejemplo sin internet) se reintenta ahora.
        cola = fallidas + cola
        fallidas = []
        guard !cola.isEmpty else { return }

        procesando = true
        Task {
            while !cola.isEmpty {
                let operacion = cola.removeFirst()
                do {
                    switch operacion {
                    case .guardar(let documento):
                        try await FirestoreClient.guardar(coleccion: documento.coleccion,
                                                          id: documento.id, campos: documento.campos)
                    case .eliminar(let coleccion, let id):
                        try await FirestoreClient.eliminar(coleccion: coleccion, id: id)
                    }
                } catch {
                    print("[Sync] No se pudo enviar un cambio: \(error.localizedDescription)")
                    fallidas.append(operacion)
                }
            }
            procesando = false
        }
    }

    // MARK: - Subir todo (la nube queda igual que este dispositivo)

    func subirTodo() async throws -> Resumen {
        guard FirebaseConfig.estaConfigurado else { throw ErrorREST.sinConfiguracion }
        cola.removeAll()
        fallidas.removeAll()

        var resumen = Resumen()
        let locales = Self.todosLosDocumentos()

        for coleccion in Self.colecciones {
            let propios = locales.filter { $0.coleccion == coleccion }
            let idsPropios = Set(propios.map { $0.id })
            let remotos = try await FirestoreClient.listar(coleccion: coleccion)

            for documento in propios {
                try await FirestoreClient.guardar(coleccion: coleccion, id: documento.id, campos: documento.campos)
                resumen.subidos += 1
            }
            for remoto in remotos where !idsPropios.contains(remoto.id) {
                try await FirestoreClient.eliminar(coleccion: coleccion, id: remoto.id)
                resumen.eliminados += 1
            }
        }
        return resumen
    }

    // MARK: - Descargar todo (se agrega o actualiza lo que viene de la nube)

    func descargarTodo() async throws -> Resumen {
        guard FirebaseConfig.estaConfigurado else { throw ErrorREST.sinConfiguracion }

        // 1) Primero se lee todo de la red (aquí puede haber esperas).
        let docsPlanes = try await FirestoreClient.listar(coleccion: "planes")
        let docsSocios = try await FirestoreClient.listar(coleccion: "socios")
        let docsSuscripciones = try await FirestoreClient.listar(coleccion: "suscripciones")
        let docsPagos = try await FirestoreClient.listar(coleccion: "pagos")
        let docsAsistencias = try await FirestoreClient.listar(coleccion: "asistencias")

        // 2) Luego se mezcla con Core Data de una sola vez, sin esperas en medio.
        //    Mientras tanto no se envían cambios de vuelta a Firestore.
        aplicandoDescarga = true
        defer { aplicandoDescarga = false }

        var resumen = Resumen()
        let contexto = DataStore.context

        var planes = Self.indexar(DataStore.fetch(Plan.self)) { $0.id }
        var socios = Self.indexar(DataStore.fetch(Socio.self)) { $0.id }
        var suscripciones = Self.indexar(DataStore.fetch(Suscripcion.self)) { $0.id }
        let pagos = Self.indexar(DataStore.fetch(Pago.self)) { $0.id }
        let asistencias = Self.indexar(DataStore.fetch(Asistencia.self)) { $0.id }

        for doc in docsPlanes {
            guard let uuid = UUID(uuidString: doc.id) else { resumen.omitidos += 1; continue }
            let plan: Plan
            if let existente = planes[uuid] {
                plan = existente
                resumen.actualizados += 1
            } else {
                plan = Plan(context: contexto)
                plan.id = uuid
                planes[uuid] = plan
                resumen.creados += 1
            }
            if let valor = doc.texto("nombre") { plan.nombre = valor }
            if let valor = doc.decimal("precio") { plan.precio = valor }
            if let valor = doc.entero("duracionDias") { plan.duracionDias = Int32(clamping: valor) }
        }

        for doc in docsSocios {
            guard let uuid = UUID(uuidString: doc.id) else { resumen.omitidos += 1; continue }
            let socio: Socio
            if let existente = socios[uuid] {
                socio = existente
                resumen.actualizados += 1
            } else {
                socio = Socio(context: contexto)
                socio.id = uuid
                socios[uuid] = socio
                resumen.creados += 1
            }
            if let valor = doc.texto("nombres") { socio.nombres = valor }
            if let valor = doc.texto("apellidos") { socio.apellidos = valor }
            if let valor = doc.texto("dni") { socio.dni = valor }
            if let valor = doc.texto("telefono") { socio.telefono = valor }
            if let valor = doc.texto("email") { socio.email = valor }
            if let valor = doc.booleano("activo") { socio.activo = valor }
            if let valor = doc.fecha("fechaRegistro") { socio.fechaRegistro = valor }
        }

        for doc in docsSuscripciones {
            guard let uuid = UUID(uuidString: doc.id),
                  let socio = Self.buscar(doc.texto("socioId"), en: socios),
                  let plan = Self.buscar(doc.texto("planId"), en: planes) else { resumen.omitidos += 1; continue }
            let suscripcion: Suscripcion
            if let existente = suscripciones[uuid] {
                suscripcion = existente
                resumen.actualizados += 1
            } else {
                suscripcion = Suscripcion(context: contexto)
                suscripcion.id = uuid
                suscripciones[uuid] = suscripcion
                resumen.creados += 1
            }
            suscripcion.socio = socio
            suscripcion.plan = plan
            if let valor = doc.fecha("fechaInicio") { suscripcion.fechaInicio = valor }
            if let valor = doc.fecha("fechaVencimiento") { suscripcion.fechaVencimiento = valor }
            if let valor = doc.decimal("precio") { suscripcion.precio = valor }
        }

        for doc in docsPagos {
            guard let uuid = UUID(uuidString: doc.id),
                  let suscripcion = Self.buscar(doc.texto("suscripcionId"), en: suscripciones) else {
                resumen.omitidos += 1
                continue
            }
            let pago: Pago
            if let existente = pagos[uuid] {
                pago = existente
                resumen.actualizados += 1
            } else {
                pago = Pago(context: contexto)
                pago.id = uuid
                resumen.creados += 1
            }
            pago.suscripcion = suscripcion
            if let valor = doc.decimal("monto") { pago.monto = valor }
            if let valor = doc.texto("metodo") { pago.metodo = valor }
            if let valor = doc.texto("numeroOperacion") { pago.numeroOperacion = valor }
            if let valor = doc.fecha("fecha") { pago.fecha = valor }
        }

        for doc in docsAsistencias {
            guard let uuid = UUID(uuidString: doc.id),
                  let socio = Self.buscar(doc.texto("socioId"), en: socios) else {
                resumen.omitidos += 1
                continue
            }
            let asistencia: Asistencia
            if let existente = asistencias[uuid] {
                asistencia = existente
                resumen.actualizados += 1
            } else {
                asistencia = Asistencia(context: contexto)
                asistencia.id = uuid
                resumen.creados += 1
            }
            asistencia.socio = socio
            if let valor = doc.fecha("fecha") { asistencia.fecha = valor }
            if let valor = doc.texto("resultado") { asistencia.resultado = valor }
        }

        try DataStore.save()
        return resumen
    }

    // MARK: - Utilidades

    private static func indexar<T: NSManagedObject>(_ objetos: [T], clave: (T) -> UUID) -> [UUID: T] {
        var indice: [UUID: T] = [:]
        for objeto in objetos {
            indice[clave(objeto)] = objeto
        }
        return indice
    }

    private static func buscar<T>(_ idTexto: String?, en indice: [UUID: T]) -> T? {
        guard let idTexto = idTexto, let uuid = UUID(uuidString: idTexto) else { return nil }
        return indice[uuid]
    }

    private static func todosLosDocumentos() -> [DocumentoLocal] {
        var objetos: [NSManagedObject] = []
        objetos.append(contentsOf: DataStore.fetch(Plan.self).map { $0 as NSManagedObject })
        objetos.append(contentsOf: DataStore.fetch(Socio.self).map { $0 as NSManagedObject })
        objetos.append(contentsOf: DataStore.fetch(Suscripcion.self).map { $0 as NSManagedObject })
        objetos.append(contentsOf: DataStore.fetch(Pago.self).map { $0 as NSManagedObject })
        objetos.append(contentsOf: DataStore.fetch(Asistencia.self).map { $0 as NSManagedObject })
        return objetos.compactMap { documento(de: $0) }
    }

    /// Convierte un objeto de Core Data en el documento que se guarda en Firestore.
    /// Devuelve nil para objetos que no se sincronizan (por ejemplo, el administrador).
    private static func documento(de objeto: NSManagedObject) -> DocumentoLocal? {
        typealias F = FirestoreClient

        if let plan = objeto as? Plan {
            return DocumentoLocal(coleccion: "planes", id: plan.id.uuidString, campos: [
                "nombre": F.texto(plan.nombre),
                "precio": F.decimal(plan.precio),
                "duracionDias": F.entero(Int(plan.duracionDias))
            ])
        }
        if let socio = objeto as? Socio {
            return DocumentoLocal(coleccion: "socios", id: socio.id.uuidString, campos: [
                "nombres": F.texto(socio.nombres),
                "apellidos": F.texto(socio.apellidos),
                "dni": F.texto(socio.dni),
                "telefono": F.texto(socio.telefono),
                "email": F.texto(socio.email),
                "activo": F.booleano(socio.activo),
                "fechaRegistro": F.fecha(socio.fechaRegistro)
            ])
        }
        if let suscripcion = objeto as? Suscripcion {
            var campos: [String: Any] = [
                "fechaInicio": F.fecha(suscripcion.fechaInicio),
                "fechaVencimiento": F.fecha(suscripcion.fechaVencimiento),
                "precio": F.decimal(suscripcion.precio)
            ]
            if let socio = suscripcion.socio { campos["socioId"] = F.texto(socio.id.uuidString) }
            if let plan = suscripcion.plan { campos["planId"] = F.texto(plan.id.uuidString) }
            return DocumentoLocal(coleccion: "suscripciones", id: suscripcion.id.uuidString, campos: campos)
        }
        if let pago = objeto as? Pago {
            var campos: [String: Any] = [
                "monto": F.decimal(pago.monto),
                "metodo": F.texto(pago.metodo),
                "numeroOperacion": F.texto(pago.numeroOperacion),
                "fecha": F.fecha(pago.fecha)
            ]
            if let suscripcion = pago.suscripcion { campos["suscripcionId"] = F.texto(suscripcion.id.uuidString) }
            return DocumentoLocal(coleccion: "pagos", id: pago.id.uuidString, campos: campos)
        }
        if let asistencia = objeto as? Asistencia {
            var campos: [String: Any] = [
                "fecha": F.fecha(asistencia.fecha),
                "resultado": F.texto(asistencia.resultado)
            ]
            if let socio = asistencia.socio { campos["socioId"] = F.texto(socio.id.uuidString) }
            return DocumentoLocal(coleccion: "asistencias", id: asistencia.id.uuidString, campos: campos)
        }
        return nil
    }
}
