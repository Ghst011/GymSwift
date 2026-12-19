import UIKit
internal import CoreData

class SuscripcionFormVC: UIViewController, UIPickerViewDataSource, UIPickerViewDelegate, UITextFieldDelegate {

    @IBOutlet weak var socioField: UITextField!
    @IBOutlet weak var planField: UITextField!
    @IBOutlet weak var fechaInicioPicker: UIDatePicker!
    @IBOutlet weak var venceLabel: UILabel!
    @IBOutlet weak var precioLabel: UILabel!
    @IBOutlet weak var estadoLabel: UILabel!

    /// nil = suscripción nueva; con valor = edición.
    var suscripcion: Suscripcion?

    /// Socio ya elegido cuando se llega desde "Renovar suscripción" en el detalle del socio.
    var socioInicial: Socio?

    private var socios: [Socio] = []
    private var planes: [Plan] = []
    private var socioSeleccionado: Socio?
    private var planSeleccionado: Plan?
    private let socioPicker = UIPickerView()
    private let planPicker = UIPickerView()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = suscripcion == nil ? "Nueva suscripción" : "Editar suscripción"

        socios = DataStore.fetch(Socio.self, predicate: NSPredicate(format: "activo == YES"),
                                 sort: [NSSortDescriptor(key: "apellidos", ascending: true),
                                        NSSortDescriptor(key: "nombres", ascending: true)])
        planes = DataStore.fetch(Plan.self, sort: [NSSortDescriptor(key: "duracionDias", ascending: true)])

        configurar(socioField, con: socioPicker)
        configurar(planField, con: planPicker)

        if let s = suscripcion {
            socioSeleccionado = s.socio
            planSeleccionado = s.plan
            fechaInicioPicker.date = s.fechaInicio
            socioField.text = s.socio?.nombreCompleto
            planField.text = s.plan?.resumen
            // el socio de una suscripción existente puede estar inactivo: igual debe aparecer
            if let socio = s.socio, !socios.contains(socio) { socios.append(socio) }
            if let socio = s.socio, let fila = socios.firstIndex(of: socio) {
                socioPicker.selectRow(fila, inComponent: 0, animated: false)
            }
            if let plan = s.plan, let fila = planes.firstIndex(of: plan) {
                planPicker.selectRow(fila, inComponent: 0, animated: false)
            }
        }
        if suscripcion == nil, let socio = socioInicial {
            navigationItem.title = "Renovar suscripción"
            if !socios.contains(socio) { socios.append(socio) }
            socioSeleccionado = socio
            socioField.text = socio.nombreCompleto
            if let fila = socios.firstIndex(of: socio) {
                socioPicker.selectRow(fila, inComponent: 0, animated: false)
            }
            if let ultima = socio.ultimaSuscripcion {
                // Se sugiere el mismo plan y que la renovación empiece cuando vence la actual.
                if let plan = ultima.plan {
                    planSeleccionado = plan
                    planField.text = plan.resumen
                    if let fila = planes.firstIndex(of: plan) {
                        planPicker.selectRow(fila, inComponent: 0, animated: false)
                    }
                }
                if ultima.fechaVencimiento > Date() {
                    fechaInicioPicker.date = ultima.fechaVencimiento
                }
            }
        }
        actualizarResumen()
        ocultarTecladoAlTocar()
    }

    // MARK: - Configuración de los selectores

    private func configurar(_ campo: UITextField, con picker: UIPickerView) {
        picker.dataSource = self
        picker.delegate = self
        campo.delegate = self
        campo.inputView = picker
        campo.inputAccessoryView = barraListo()
        campo.tintColor = .clear // sin cursor: el valor se elige solo con el selector
    }

    private func barraListo() -> UIToolbar {
        let barra = UIToolbar()
        barra.sizeToFit()
        barra.items = [
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
            UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(cerrarTeclado))
        ]
        return barra
    }

    // MARK: - Resumen (vence, precio, estado)

    private func actualizarResumen() {
        guard let plan = planSeleccionado else {
            venceLabel.text = "Vence el: —"
            precioLabel.text = "Precio: —"
            estadoLabel.text = "Estado: —"
            return
        }
        let vencimiento = Suscripcion.calcularVencimiento(inicio: fechaInicioPicker.date,
                                                          duracionDias: Int(plan.duracionDias))
        venceLabel.text = "Vence el: \(Formato.fecha.string(from: vencimiento))"
        precioLabel.text = "Precio: \(Formato.moneda(plan.precio))"
        estadoLabel.text = "Estado: \(Suscripcion.estado(paraVencimiento: vencimiento).rawValue)"
    }

    @IBAction func fechaCambiada(_ sender: Any) {
        actualizarResumen()
    }

    // MARK: - Guardar y registrar pago

    @IBAction func guardarYPagarTapped(_ sender: Any) {
        guard let socio = socioSeleccionado else {
            return mostrarAlerta("Falta información", "Selecciona un socio.")
        }
        guard let plan = planSeleccionado else {
            return mostrarAlerta("Falta información", "Selecciona un plan.")
        }
        let inicio = fechaInicioPicker.date
        let vencimiento = Suscripcion.calcularVencimiento(inicio: inicio, duracionDias: Int(plan.duracionDias))

        let objetivo = suscripcion ?? Suscripcion(context: DataStore.context)
        objetivo.socio = socio
        objetivo.plan = plan
        objetivo.fechaInicio = inicio
        objetivo.fechaVencimiento = vencimiento
        objetivo.precio = plan.precio

        do {
            try DataStore.save()
        } catch {
            mostrarError(error)
            return
        }
        suscripcion = objetivo // si el usuario vuelve atrás y repite, se edita la misma suscripción
        performSegue(withIdentifier: "showPagoForm", sender: objetivo)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == "showPagoForm",
              let destino = segue.destination as? PagoFormVC else { return }
        destino.suscripcion = sender as? Suscripcion
    }

    // MARK: - UIPickerViewDataSource / Delegate

    func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        pickerView === socioPicker ? socios.count : planes.count
    }

    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        pickerView === socioPicker ? socios[row].nombreCompleto : planes[row].resumen
    }

    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        if pickerView === socioPicker {
            guard row < socios.count else { return }
            socioSeleccionado = socios[row]
            socioField.text = socios[row].nombreCompleto
        } else {
            guard row < planes.count else { return }
            planSeleccionado = planes[row]
            planField.text = planes[row].resumen
        }
        actualizarResumen()
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        if textField === socioField && socios.isEmpty {
            mostrarAlerta("Sin socios", "Primero registra un socio activo en la pestaña Socios.")
            return false
        }
        if textField === planField && planes.isEmpty {
            mostrarAlerta("Sin planes", "Primero crea un plan desde el botón Planes.")
            return false
        }
        return true
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        // Si el usuario toca "Listo" sin mover el selector, se queda con la primera fila.
        if textField === socioField && socioSeleccionado == nil {
            pickerView(socioPicker, didSelectRow: 0, inComponent: 0)
        } else if textField === planField && planSeleccionado == nil {
            pickerView(planPicker, didSelectRow: 0, inComponent: 0)
        }
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange,
                   replacementString string: String) -> Bool {
        false // solo se elige con el selector
    }
}
