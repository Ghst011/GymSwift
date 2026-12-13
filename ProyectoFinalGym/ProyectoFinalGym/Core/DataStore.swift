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
            let planes: [(String, Double, Int32)] = [
                ("Mensual", 80, 30),
                ("Trimestral", 210, 90),
                ("Anual", 750, 365)
            ]
            for (nombre, precio, dias) in planes {
                let plan = Plan(context: context)
                plan.nombre = nombre
                plan.precio = precio
                plan.duracionDias = dias
            }
            try? save()
        }
    }
}
