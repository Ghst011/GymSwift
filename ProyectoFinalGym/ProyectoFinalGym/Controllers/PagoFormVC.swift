import UIKit
internal import CoreData

class PagoFormVC: UIViewController {

    @IBOutlet weak var socioLabel: UILabel!
    @IBOutlet weak var planLabel: UILabel!
    @IBOutlet weak var vencimientoLabel: UILabel!
    @IBOutlet weak var montoField: UITextField!
    @IBOutlet weak var metodoControl: UISegmentedControl!
    @IBOutlet weak var operacionField: UITextField!

    /// Suscripción a la que se le registra el pago (la entrega SuscripcionFormVC).
    var suscripcion: Suscripcion?

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "Registro de pago"

        if let s = suscripcion {
            socioLabel.text = "Socio: \(s.socio?.nombreCompleto ?? "—")"
            planLabel.text = "Plan: \(s.plan?.nombre ?? "—")"
            vencimientoLabel.text = "Vencimiento: \(Formato.fecha.string(from: s.fechaVencimiento))"
            montoField.text = String(format: "%.2f", s.precio)
        }
        ocultarTecladoAlTocar()
    }

    @IBAction func guardarPagoTapped(_ sender: Any) {
        guard let suscripcion = suscripcion else {
            return mostrarAlerta("Sin suscripción", "Este pago no está asociado a ninguna suscripción.")
        }
        guard let monto = Formato.numero(montoField.text), monto > 0 else {
            return mostrarAlerta("Monto inválido", "Ingresa un monto mayor a 0.")
        }
        let metodo = metodoControl.titleForSegment(at: metodoControl.selectedSegmentIndex) ?? "Efectivo"
        let operacion = (operacionField.text ?? "").recortado
        if metodo != "Efectivo" && operacion.isEmpty {
            return mostrarAlerta("Falta información", "Ingresa el número de operación para pagos con \(metodo).")
        }

        let pago = Pago(context: DataStore.context)
        pago.monto = monto
        pago.metodo = metodo
        pago.numeroOperacion = operacion
        pago.suscripcion = suscripcion

        do {
            try DataStore.save()
        } catch {
            mostrarError(error)
            return
        }
        mostrarAlerta("Pago registrado", "\(Formato.moneda(monto)) con \(metodo).") { [weak self] in
            self?.navigationController?.popToRootViewController(animated: true)
        }
    }
}
