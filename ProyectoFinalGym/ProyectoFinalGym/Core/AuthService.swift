import Foundation
internal import CoreData
import CryptoKit

/// Login del administrador. La contraseña se guarda en Core Data como hash SHA-256 con sal.
enum AuthService {

    static let usuarioPorDefecto = "admin"
    static let passwordPorDefecto = "admin123"

    static func hash(_ password: String, salt: String) -> String {
        let digest = SHA256.hash(data: Data((salt + password).utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    static func crearAdministradorPorDefectoSiHaceFalta() {
        guard DataStore.fetch(Administrador.self).isEmpty else { return }
        crearAdministrador(usuario: usuarioPorDefecto, password: passwordPorDefecto)
    }

    static func crearAdministrador(usuario: String, password: String) {
        let admin = Administrador(context: DataStore.context)
        let salt = UUID().uuidString
        admin.usuario = usuario
        admin.salt = salt
        admin.passwordHash = hash(password, salt: salt)
        try? DataStore.save()
    }

    static func validar(usuario: String, password: String) -> Bool {
        let predicate = NSPredicate(format: "usuario ==[c] %@", usuario)
        guard let admin = DataStore.fetch(Administrador.self, predicate: predicate).first else { return false }
        return hash(password, salt: admin.salt) == admin.passwordHash
    }
}
