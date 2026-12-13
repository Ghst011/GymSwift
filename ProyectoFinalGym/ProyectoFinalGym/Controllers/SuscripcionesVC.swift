import UIKit
internal import CoreData

/// Raíz de la pestaña "Suscripciones". Desde aquí se llega a Planes (botón izquierdo).
class SuscripcionesVC: UITableViewController {

    private var suscripciones: [Suscripcion] = []

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargar()
    }

    private func cargar() {
        suscripciones = DataStore.fetch(Suscripcion.self,
                                        sort: [NSSortDescriptor(key: "fechaVencimiento", ascending: false)])
        tableView.reloadData()
        tableView.mostrarVacio(suscripciones.isEmpty, mensaje: "Aún no hay suscripciones.\nToca + para crear una.")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        suscripciones.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SuscripcionCell", for: indexPath)
        let s = suscripciones[indexPath.row]
        cell.textLabel?.text = "\(s.socio?.nombreCompleto ?? "Sin socio") · \(s.plan?.nombre ?? "Sin plan")"
        cell.detailTextLabel?.text = "Vence: \(Formato.fecha.string(from: s.fechaVencimiento)) · \(s.estado.rawValue)"
        switch s.estado {
        case .vencida: cell.detailTextLabel?.textColor = .systemRed
        case .porVencer: cell.detailTextLabel?.textColor = .systemOrange
        case .vigente: cell.detailTextLabel?.textColor = .secondaryLabel
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle,
                            forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let s = suscripciones[indexPath.row]
        confirmarEliminacion("Se eliminará la suscripción y sus pagos registrados.") { [weak self] in
            DataStore.context.delete(s)
            do {
                try DataStore.save()
            } catch {
                self?.mostrarError(error)
            }
            self?.cargar()
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == "showSuscripcionForm",
              let destino = segue.destination as? SuscripcionFormVC else { return }
        if let celda = sender as? UITableViewCell, let indexPath = tableView.indexPath(for: celda) {
            destino.suscripcion = suscripciones[indexPath.row]
        }
    }
}
