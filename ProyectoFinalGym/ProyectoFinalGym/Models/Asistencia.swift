internal import CoreData

/// Registro de una entrada al gimnasio (check-in aceptado).
@objc(Asistencia)
class Asistencia: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var fecha: Date
    @NSManaged var resultado: String   // "Vigente" o "Por vencer"
    @NSManaged var socio: Socio?

    override func awakeFromInsert() {
        super.awakeFromInsert()
        id = UUID()
        fecha = Date()
    }
}
