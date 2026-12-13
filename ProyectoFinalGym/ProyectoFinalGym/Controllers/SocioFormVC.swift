import UIKit
internal import CoreData

class SocioFormVC: UIViewController {

    @IBOutlet weak var nombresField: UITextField!
    @IBOutlet weak var apellidosField: UITextField!
    @IBOutlet weak var dniField: UITextField!
    @IBOutlet weak var telefonoField: UITextField!
    @IBOutlet weak var emailField: UITextField!
    @IBOutlet weak var activoSwitch: UISwitch!

    /// nil = socio nuevo; con valor = edición.
    var socio: Socio?

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = socio == nil ? "Nuevo socio" : "Editar socio"

        if let socio = socio {
            nombresField.text = socio.nombres
            apellidosField.text = socio.apellidos
            dniField.text = socio.dni
            telefonoField.text = socio.telefono
            emailField.text = socio.email
            activoSwitch.isOn = socio.activo
        }
        ocultarTecladoAlTocar()
    }

    @IBAction func guardarTapped(_ sender: Any) {
        let nombres = (nombresField.text ?? "").recortado
        let apellidos = (apellidosField.text ?? "").recortado
        let dni = (dniField.text ?? "").recortado
        let telefono = (telefonoField.text ?? "").recortado
        let email = (emailField.text ?? "").recortado

        guard !nombres.isEmpty else { return mostrarAlerta("Falta información", "Ingresa los nombres.") }
        guard !apellidos.isEmpty else { return mostrarAlerta("Falta información", "Ingresa los apellidos.") }
        guard dni.count == 8, dni.allSatisfy({ ("0"..."9").contains($0) }) else {
            return mostrarAlerta("DNI inválido", "El DNI debe tener 8 dígitos.")
        }
        if !email.isEmpty && !(email.contains("@") && email.contains(".")) {
            return mostrarAlerta("Email inválido", "Revisa el correo electrónico.")
        }

        let repetidos = DataStore.fetch(Socio.self, predicate: NSPredicate(format: "dni == %@", dni))
            .filter { $0 != socio }
        guard repetidos.isEmpty else {
            return mostrarAlerta("DNI repetido", "Ya existe un socio con ese DNI.")
        }

        let objetivo = socio ?? Socio(context: DataStore.context)
        objetivo.nombres = nombres
        objetivo.apellidos = apellidos
        objetivo.dni = dni
        objetivo.telefono = telefono
        objetivo.email = email
        objetivo.activo = activoSwitch.isOn

        do {
            try DataStore.save()
            navigationController?.popViewController(animated: true)
        } catch {
            mostrarError(error)
        }
    }
}
