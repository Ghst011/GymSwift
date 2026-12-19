import UIKit
internal import CoreData

/// Acceso centralizado a Core Data.
enum DataStore {

    static var context: NSManagedObjectContext {
        // swiftlint:disable:next force_cast
        (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }

    static func fetch<T: NSManagedObject>(_ tipo: T.Type,
                                          predicate: NSPredicate? = nil,
                                          sort: [NSSortDescriptor] = []) -> [T] {
        let request = NSFetchRequest<T>(entityName: String(describing: tipo))
        request.predicate = predicate
        request.sortDescriptors = sort
        return (try? context.fetch(request)) ?? []
    }

    /// Guarda los cambios. Si falla, deshace y relanza el error.
    static func save() throws {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    // MARK: - Datos iniciales

    /// Crea el administrador por defecto y algunos planes la primera vez que se abre la app.
    static func sembrarDatosIniciales() {
        AuthService.crearAdministradorPorDefectoSiHaceFalta()

        if fetch(Plan.self).isEmpty {
            // IDs fijos: si otro equipo también crea estos planes, en la nube son los mismos y no se duplican.
            let planes: [(String, String, Double, Int32)] = [
                ("00000000-0000-0000-0000-00000000A001", "Mensual", 80, 30),
                ("00000000-0000-0000-0000-00000000A002", "Trimestral", 210, 90),
                ("00000000-0000-0000-0000-00000000A003", "Anual", 750, 365)
            ]
            for (id, nombre, precio, dias) in planes {
                let plan = Plan(context: context)
                plan.id = UUID(uuidString: id) ?? UUID()
                plan.nombre = nombre
                plan.precio = precio
                plan.duracionDias = dias
            }
            try? save()
        }
    }
}
