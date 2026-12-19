internal import CoreData

enum EstadoSuscripcion: String {
    case vigente = "Vigente"
    case porVencer = "Por vencer"
    case vencida = "Vencida"
}

@objc(Suscripcion)
class Suscripcion: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var fechaInicio: Date
    @NSManaged var fechaVencimiento: Date
    @NSManaged var precio: Double
    @NSManaged var socio: Socio?
    @NSManaged var plan: Plan?
    @NSManaged var pagos: NSSet?

    override func awakeFromInsert() {
        super.awakeFromInsert()
        id = UUID()
        fechaInicio = Date()
        fechaVencimiento = Date()
    }

    var estado: EstadoSuscripcion { Suscripcion.estado(paraVencimiento: fechaVencimiento) }

    /// Días que faltan para vencer (0 = vence hoy, negativo = ya venció).
    var diasRestantes: Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()),
                                  to: cal.startOfDay(for: fechaVencimiento)).day ?? 0
    }

    /// Vigente, por vencer (faltan 7 días o menos) o vencida.
    static func estado(paraVencimiento vencimiento: Date) -> EstadoSuscripcion {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        let venc = cal.startOfDay(for: vencimiento)
        if venc < hoy { return .vencida }
        let dias = cal.dateComponents([.day], from: hoy, to: venc).day ?? 0
        return dias <= 7 ? .porVencer : .vigente
    }

    static func calcularVencimiento(inicio: Date, duracionDias: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: duracionDias, to: inicio) ?? inicio
    }

    /// Una sola suscripción por socio: la de vencimiento más lejano.
    /// Así una renovación no cuenta dos veces (dashboard, avisos).
    static func ultimasPorSocio() -> [Suscripcion] {
        var ultima: [NSManagedObjectID: Suscripcion] = [:]
        for s in DataStore.fetch(Suscripcion.self) {
            guard let socio = s.socio else { continue }
            if let actual = ultima[socio.objectID], actual.fechaVencimiento >= s.fechaVencimiento { continue }
            ultima[socio.objectID] = s
        }
        return Array(ultima.values)
    }
}
