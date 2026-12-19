import Foundation

enum ErrorREST: LocalizedError {
    case sinConfiguracion
    case urlInvalida
    case respuestaInvalida
    case servidor(codigo: Int, mensaje: String)

    var errorDescription: String? {
        switch self {
        case .sinConfiguracion:
            return "Falta el archivo GoogleService-Info.plist en el proyecto."
        case .urlInvalida:
            return "No se pudo armar la URL del servicio."
        case .respuestaInvalida:
            return "El servidor respondió con un formato inesperado."
        case .servidor(let codigo, let mensaje):
            return "Error \(codigo) del servidor: \(mensaje)"
        }
    }
}

/// Documento de Firestore ya leído: su id y sus campos tal como los entrega la API REST
/// (cada campo viene como {"stringValue": ...}, {"integerValue": ...}, etc.).
struct DocumentoRemoto {
    let id: String
    let campos: [String: Any]

    private func valor(_ clave: String) -> [String: Any]? {
        campos[clave] as? [String: Any]
    }

    func texto(_ clave: String) -> String? {
        valor(clave)?["stringValue"] as? String
    }

    func decimal(_ clave: String) -> Double? {
        guard let valor = valor(clave) else { return nil }
        if let numero = valor["doubleValue"] as? NSNumber { return numero.doubleValue }
        if let texto = valor["integerValue"] as? String { return Double(texto) }
        if let numero = valor["integerValue"] as? NSNumber { return numero.doubleValue }
        return nil
    }

    func entero(_ clave: String) -> Int? {
        guard let valor = valor(clave) else { return nil }
        if let texto = valor["integerValue"] as? String { return Int(texto) }
        if let numero = valor["integerValue"] as? NSNumber { return numero.intValue }
        if let numero = valor["doubleValue"] as? NSNumber { return numero.intValue }
        return nil
    }

    func booleano(_ clave: String) -> Bool? {
        valor(clave)?["booleanValue"] as? Bool
    }

    func fecha(_ clave: String) -> Date? {
        guard let texto = valor(clave)?["timestampValue"] as? String else { return nil }
        return FirestoreClient.parsearFecha(texto)
    }
}

/// Cliente de la API REST de Firestore usando URLSession.
/// Documentación: https://firebase.google.com/docs/firestore/reference/rest
///
///   GET    .../documents/{coleccion}        -> listar documentos
///   PATCH  .../documents/{coleccion}/{id}   -> crear o actualizar (upsert)
///   DELETE .../documents/{coleccion}/{id}   -> eliminar
enum FirestoreClient {

    // MARK: - Peticiones

    private static func enviar(metodo: String, ruta: String,
                               query: [URLQueryItem] = [], cuerpo: Data? = nil) async throws -> Data {
        guard let proyecto = FirebaseConfig.proyectoId, let clave = FirebaseConfig.apiKey,
              FirebaseConfig.estaConfigurado else {
            throw ErrorREST.sinConfiguracion
        }
        let base = "https://firestore.googleapis.com/v1/projects/\(proyecto)/databases/(default)/documents/\(ruta)"
        guard var componentes = URLComponents(string: base) else { throw ErrorREST.urlInvalida }
        componentes.queryItems = query + [URLQueryItem(name: "key", value: clave)]
        guard let url = componentes.url else { throw ErrorREST.urlInvalida }

        var peticion = URLRequest(url: url)
        peticion.httpMethod = metodo
        peticion.timeoutInterval = 20
        peticion.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // Si la API key está restringida a la app iOS, Google exige este encabezado.
        if let bundle = Bundle.main.bundleIdentifier {
            peticion.setValue(bundle, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        }
        peticion.httpBody = cuerpo

        let (datos, respuesta) = try await URLSession.shared.data(for: peticion)
        guard let http = respuesta as? HTTPURLResponse else { throw ErrorREST.respuestaInvalida }

        let correcto = (200...299).contains(http.statusCode) || (metodo == "DELETE" && http.statusCode == 404)
        guard correcto else {
            throw ErrorREST.servidor(codigo: http.statusCode, mensaje: mensajeDeError(en: datos))
        }
        return datos
    }

    private static func mensajeDeError(en datos: Data) -> String {
        if let json = try? JSONSerialization.jsonObject(with: datos) as? [String: Any],
           let error = json["error"] as? [String: Any],
           let mensaje = error["message"] as? String {
            return mensaje
        }
        return "sin detalle"
    }

    // MARK: - Operaciones

    static func listar(coleccion: String) async throws -> [DocumentoRemoto] {
        var resultado: [DocumentoRemoto] = []
        var token: String?
        repeat {
            var query = [URLQueryItem(name: "pageSize", value: "300")]
            if let token = token {
                query.append(URLQueryItem(name: "pageToken", value: token))
            }
            let datos = try await enviar(metodo: "GET", ruta: coleccion, query: query)
            guard let json = try JSONSerialization.jsonObject(with: datos) as? [String: Any] else {
                throw ErrorREST.respuestaInvalida
            }
            let documentos = (json["documents"] as? [[String: Any]]) ?? []
            for documento in documentos {
                guard let nombre = documento["name"] as? String,
                      let id = nombre.split(separator: "/").last else { continue }
                resultado.append(DocumentoRemoto(id: String(id),
                                                 campos: (documento["fields"] as? [String: Any]) ?? [:]))
            }
            token = json["nextPageToken"] as? String
        } while token != nil
        return resultado
    }

    /// Crea el documento si no existe o reemplaza sus campos si ya existe.
    static func guardar(coleccion: String, id: String, campos: [String: Any]) async throws {
        let cuerpo = try JSONSerialization.data(withJSONObject: ["fields": campos])
        _ = try await enviar(metodo: "PATCH", ruta: "\(coleccion)/\(id)", cuerpo: cuerpo)
    }

    static func eliminar(coleccion: String, id: String) async throws {
        _ = try await enviar(metodo: "DELETE", ruta: "\(coleccion)/\(id)")
    }

    // MARK: - Valores de Firestore

    static func texto(_ valor: String) -> [String: Any] { ["stringValue": valor] }
    static func decimal(_ valor: Double) -> [String: Any] { ["doubleValue": valor] }
    static func entero(_ valor: Int) -> [String: Any] { ["integerValue": String(valor)] }
    static func booleano(_ valor: Bool) -> [String: Any] { ["booleanValue": valor] }
    static func fecha(_ valor: Date) -> [String: Any] { ["timestampValue": formatoFecha.string(from: valor)] }

    private static let formatoFecha: ISO8601DateFormatter = {
        let formato = ISO8601DateFormatter()
        formato.formatOptions = [.withInternetDateTime]
        return formato
    }()

    /// Firestore devuelve fechas como "2026-12-18T15:04:05.123456Z": se quitan los decimales y se lee.
    static func parsearFecha(_ texto: String) -> Date? {
        let sinFraccion = texto.replacingOccurrences(of: "\\.\\d+", with: "", options: .regularExpression)
        return formatoFecha.date(from: sinFraccion)
    }
}
