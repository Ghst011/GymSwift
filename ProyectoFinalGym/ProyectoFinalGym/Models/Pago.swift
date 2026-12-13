internal import CoreData

@objc(Pago)
class Pago: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var monto: Double
    @NSManaged var metodo: String
    @NSManaged var numeroOperacion: String
    @NSManaged var fecha: Date
    @NSManaged var suscripcion: Suscripcion?

    override func awakeFromInsert() {
        super.awakeFromInsert()
        id = UUID()
        fecha = Date()
    }
}
