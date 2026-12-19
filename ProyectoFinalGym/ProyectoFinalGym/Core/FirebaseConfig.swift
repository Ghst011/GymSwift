import Foundation

/// Lee la configuración de Firebase desde el archivo GoogleService-Info.plist
/// (el que se descarga al registrar la app iOS en la consola de Firebase).
/// Solo se usan PROJECT_ID y API_KEY para armar las URLs de la API REST de Firestore.
enum FirebaseConfig {

    private static let datos: NSDictionary? = {
        guard let url = Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") else {
            return nil
        }
        return NSDictionary(contentsOf: url)
    }()

    static var proyectoId: String? {
        datos?["PROJECT_ID"] as? String
    }

    static var apiKey: String? {
        datos?["API_KEY"] as? String
    }

    /// false si falta el plist: la app sigue funcionando solo con Core Data.
    static var estaConfigurado: Bool {
        !(proyectoId ?? "").isEmpty && !(apiKey ?? "").isEmpty
    }
}
