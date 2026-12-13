internal import CoreData

@objc(Administrador)
class Administrador: NSManagedObject {
    @NSManaged var usuario: String
    @NSManaged var salt: String
    @NSManaged var passwordHash: String
}
