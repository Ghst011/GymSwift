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

    override func awakeFromInsert() {
        super.awakeFromInsert()
        id = UUID()
        fechaRegistro = Date()
    }

    var nombreCompleto: String { "\(nombres) \(apellidos)" }

    var listaSuscripciones: [Suscripcion] {
        (suscripciones?.allObjects as? [Suscripcion]) ?? []
    }
}
