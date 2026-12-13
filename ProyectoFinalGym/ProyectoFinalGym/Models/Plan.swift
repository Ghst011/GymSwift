internal import CoreData

@objc(Plan)
class Plan: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var nombre: String
    @NSManaged var precio: Double
    @NSManaged var duracionDias: Int32
    @NSManaged var suscripciones: NSSet?

    override func awakeFromInsert() {
        super.awakeFromInsert()
        id = UUID()
    }

    var cantidadSuscripciones: Int { suscripciones?.count ?? 0 }

    /// Texto para pickers y listas: "Mensual — S/ 80.00"
    var resumen: String { "\(nombre) — \(Formato.moneda(precio))" }
}
