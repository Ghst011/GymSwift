internal import CoreData

@objc(Socio)
class Socio: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var nombres: String
    @NSManaged var apellidos: String
    @NSManaged var dni: String
    @NSManaged var telefono: String
    @NSManaged var email: String
    @NSManaged var activo: Bool
    @NSManaged var fechaRegistro: Date
    @NSManaged var suscripciones: NSSet?
    @NSManaged var asistencias: NSSet?

    override func awakeFromInsert() {
        super.awakeFromInsert()
        id = UUID()
        fechaRegistro = Date()
    }

    var nombreCompleto: String { "\(nombres) \(apellidos)" }

    var listaSuscripciones: [Suscripcion] {
        (suscripciones?.allObjects as? [Suscripcion]) ?? []
    }

    /// La suscripción con el vencimiento más lejano (la vigente o la última que tuvo).
    var ultimaSuscripcion: Suscripcion? {
        listaSuscripciones.max { $0.fechaVencimiento < $1.fechaVencimiento }
    }
}
