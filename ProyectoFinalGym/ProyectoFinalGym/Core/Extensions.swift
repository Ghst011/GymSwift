import UIKit

enum Formato {
    static let fecha: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_PE")
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()

    static let fechaHora: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_PE")
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    static func moneda(_ valor: Double) -> String {
        String(format: "S/ %.2f", valor)
    }

    /// Acepta "80", "80.5" y "80,5".
    static func numero(_ texto: String?) -> Double? {
        guard let texto = texto?.trimmingCharacters(in: .whitespaces), !texto.isEmpty else { return nil }
        return Double(texto.replacingOccurrences(of: ",", with: "."))
    }
}

extension String {
    var recortado: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

extension UIViewController {

    func mostrarAlerta(_ titulo: String, _ mensaje: String, alAceptar: (() -> Void)? = nil) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "OK", style: .default) { _ in alAceptar?() })
        present(alerta, animated: true)
    }

    func confirmarEliminacion(_ mensaje: String, alConfirmar: @escaping () -> Void) {
        let alerta = UIAlertController(title: "Eliminar", message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Eliminar", style: .destructive) { _ in alConfirmar() })
        present(alerta, animated: true)
    }

    func mostrarError(_ error: Error) {
        mostrarAlerta("No se pudo guardar", error.localizedDescription)
    }

    /// Cierra el teclado al tocar fuera de un campo.
    func ocultarTecladoAlTocar() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(UIViewController.cerrarTeclado))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    @objc func cerrarTeclado() {
        view.endEditing(true)
    }

    /// Pregunta y, si se confirma, vuelve al Login reemplazando toda la jerarquía (no se puede volver atrás).
    func cerrarSesion() {
        let alerta = UIAlertController(title: "Cerrar sesión", message: "¿Seguro que quieres salir?",
                                       preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Cerrar sesión", style: .destructive) { [weak self] _ in
            guard let window = self?.view.window,
                  let login = UIStoryboard(name: "Login", bundle: nil).instantiateInitialViewController() else { return }
            UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {
                window.rootViewController = login
            }
        })
        present(alerta, animated: true)
    }
}

extension UITableView {
    /// Muestra un mensaje centrado cuando la lista está vacía.
    func mostrarVacio(_ vacio: Bool, mensaje: String) {
        guard vacio else {
            backgroundView = nil
            return
        }
        let label = UILabel()
        label.text = mensaje
        label.textAlignment = .center
        label.numberOfLines = 0
        label.textColor = .secondaryLabel
        backgroundView = label
    }
}
