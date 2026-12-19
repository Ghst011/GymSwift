import UIKit
internal import CoreData

/// Check-in por DNI. El resultado se muestra como semáforo:
/// verde = acceso permitido, amarillo = por vencer (pasa, pero se avisa), rojo = denegado.
class CheckInVC: UIViewController, UITextFieldDelegate {

    @IBOutlet weak var dniField: UITextField!
    @IBOutlet weak var resultadoView: UIView!
    @IBOutlet weak var estadoLabel: UILabel!
    @IBOutlet weak var nombreLabel: UILabel!
    @IBOutlet weak var planLabel: UILabel!
    @IBOutlet weak var vencimientoLabel: UILabel!
    @IBOutlet weak var mensajeLabel: UILabel!

    private enum Semaforo {
        case neutro, verde, amarillo, rojo

        var color: UIColor {
            switch self {
            case .neutro: return .secondarySystemBackground
            case .verde: return UIColor.systemGreen.withAlphaComponent(0.35)
            case .amarillo: return UIColor.systemYellow.withAlphaComponent(0.45)
            case .rojo: return UIColor.systemRed.withAlphaComponent(0.35)
            }
        }

        var titulo: String {
            switch self {
            case .neutro: return "Sin verificar"
            case .verde: return "ACCESO PERMITIDO"
            case .amarillo: return "POR VENCER"
            case .rojo: return "ACCESO DENEGADO"
            }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "Check-in"
        dniField.keyboardType = .numberPad
        dniField.delegate = self
        resultadoView.layer.cornerRadius = 16
        estadoLabel.font = .boldSystemFont(ofSize: 22)
        estadoLabel.textAlignment = .center
        mensajeLabel.numberOfLines = 0
        for label in [nombreLabel, planLabel, vencimientoLabel, mensajeLabel] {
            label?.adjustsFontSizeToFitWidth = true
            label?.minimumScaleFactor = 0.6
        }
        mostrar(.neutro, nombre: "Nombre del socio", plan: "Plan", vencimiento: "Vencimiento",
                mensaje: "Ingresa el DNI y toca Verificar.")
        ocultarTecladoAlTocar()
    }

    // MARK: - Verificar

    @IBAction func verificarTapped(_ sender: Any) {
        view.endEditing(true)
        let dni = (dniField.text ?? "").recortado

        guard dni.count == 8, dni.allSatisfy({ ("0"..."9").contains($0) }) else {
            return mostrar(.rojo, nombre: "—", plan: "—", vencimiento: "—",
                           mensaje: "Ingresa un DNI de 8 dígitos.")
        }
        guard let socio = DataStore.fetch(Socio.self, predicate: NSPredicate(format: "dni == %@", dni)).first else {
            return mostrar(.rojo, nombre: "—", plan: "—", vencimiento: "—",
                           mensaje: "No existe un socio con ese DNI.")
        }
        guard socio.activo else {
            return mostrar(.rojo, nombre: socio.nombreCompleto, plan: "—", vencimiento: "—",
                           mensaje: "El socio está marcado como inactivo.")
        }
        guard let suscripcion = socio.ultimaSuscripcion else {
            return mostrar(.rojo, nombre: socio.nombreCompleto, plan: "—", vencimiento: "—",
                           mensaje: "El socio no tiene ninguna suscripción.")
        }

        let plan = "Plan: \(suscripcion.plan?.nombre ?? "—")"
        let vence = "Vence: \(Formato.fecha.string(from: suscripcion.fechaVencimiento))"

        switch suscripcion.estado {
        case .vencida:
            mostrar(.rojo, nombre: socio.nombreCompleto, plan: plan, vencimiento: vence,
                    mensaje: "Su suscripción está vencida. Debe renovar.")
        case .porVencer:
            let dias = suscripcion.diasRestantes
            let cuando = dias == 0 ? "hoy" : (dias == 1 ? "mañana" : "en \(dias) días")
            let nuevo = registrarAsistencia(de: socio, estado: .porVencer)
            mostrar(.amarillo, nombre: socio.nombreCompleto, plan: plan, vencimiento: vence,
                    mensaje: "Su suscripción vence \(cuando). Recuérdale renovar." + (nuevo ? "" : " (Ya registró asistencia hoy)"))
        case .vigente:
            let nuevo = registrarAsistencia(de: socio, estado: .vigente)
            mostrar(.verde, nombre: socio.nombreCompleto, plan: plan, vencimiento: vence,
                    mensaje: nuevo ? "¡Bienvenido!" : "Ya registró su asistencia hoy.")
        }
        dniField.text = ""
    }

    /// Guarda la asistencia. Devuelve false si ya había una hoy (no se duplica) o si falló el guardado.
    private func registrarAsistencia(de socio: Socio, estado: EstadoSuscripcion) -> Bool {
        let inicioDelDia = Calendar.current.startOfDay(for: Date())
        let deHoy = DataStore.fetch(Asistencia.self,
                                    predicate: NSPredicate(format: "socio == %@ AND fecha >= %@", socio, inicioDelDia as NSDate))
        guard deHoy.isEmpty else { return false }

        let asistencia = Asistencia(context: DataStore.context)
        asistencia.socio = socio
        asistencia.resultado = estado.rawValue
        do {
            try DataStore.save()
            return true
        } catch {
            mostrarError(error)
            return false
        }
    }

    private func mostrar(_ semaforo: Semaforo, nombre: String, plan: String, vencimiento: String, mensaje: String) {
        resultadoView.backgroundColor = semaforo.color
        estadoLabel.text = semaforo.titulo
        nombreLabel.text = nombre
        planLabel.text = plan
        vencimientoLabel.text = vencimiento
        mensajeLabel.text = mensaje
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        verificarTapped(textField)
        return true
    }
}
