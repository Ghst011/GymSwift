import UIKit
internal import CoreData

class PlanFormVC: UIViewController {

    @IBOutlet weak var nombreField: UITextField!
    @IBOutlet weak var precioField: UITextField!
    @IBOutlet weak var duracionField: UITextField!

    /// nil = plan nuevo; con valor = edición.
    var plan: Plan?

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = plan == nil ? "Nuevo plan" : "Editar plan"

        if let plan = plan {
            nombreField.text = plan.nombre
            precioField.text = String(format: "%.2f", plan.precio)
            duracionField.text = String(plan.duracionDias)
        }
        ocultarTecladoAlTocar()
    }

    @IBAction func guardarTapped(_ sender: Any) {
        let nombre = (nombreField.text ?? "").recortado
        guard !nombre.isEmpty else { return mostrarAlerta("Falta información", "Ingresa el nombre del plan.") }
        guard let precio = Formato.numero(precioField.text), precio > 0 else {
            return mostrarAlerta("Precio inválido", "Ingresa un precio mayor a 0.")
        }
        guard let duracion = Int32((duracionField.text ?? "").recortado), duracion > 0 else {
            return mostrarAlerta("Duración inválida", "Ingresa la duración en días (número entero mayor a 0).")
        }

        let objetivo = plan ?? Plan(context: DataStore.context)
        objetivo.nombre = nombre
        objetivo.precio = precio
        objetivo.duracionDias = duracion

        do {
            try DataStore.save()
            navigationController?.popViewController(animated: true)
        } catch {
            mostrarError(error)
        }
    }
}
