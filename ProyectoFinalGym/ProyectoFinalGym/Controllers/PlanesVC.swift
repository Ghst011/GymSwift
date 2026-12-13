import UIKit
internal import CoreData

class PlanesVC: UITableViewController {

    private var planes: [Plan] = []

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        planes = DataStore.fetch(Plan.self, sort: [NSSortDescriptor(key: "duracionDias", ascending: true)])
        tableView.reloadData()
        tableView.mostrarVacio(planes.isEmpty, mensaje: "Aún no hay planes.\nToca + para crear uno.")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        planes.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "PlanCell", for: indexPath)
        let plan = planes[indexPath.row]
        cell.textLabel?.text = plan.nombre
        cell.detailTextLabel?.text = "\(Formato.moneda(plan.precio)) · \(plan.duracionDias) días"
        cell.detailTextLabel?.textColor = .secondaryLabel
        return cell
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle,
                            forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let plan = planes[indexPath.row]
        guard plan.cantidadSuscripciones == 0 else {
            mostrarAlerta("No se puede eliminar", "El plan \"\(plan.nombre)\" tiene suscripciones asociadas.")
            return
        }
        confirmarEliminacion("Se eliminará el plan \"\(plan.nombre)\".") { [weak self] in
            DataStore.context.delete(plan)
            do {
                try DataStore.save()
            } catch {
                self?.mostrarError(error)
            }
            guard let self = self else { return }
            self.planes = DataStore.fetch(Plan.self, sort: [NSSortDescriptor(key: "duracionDias", ascending: true)])
            self.tableView.reloadData()
            self.tableView.mostrarVacio(self.planes.isEmpty, mensaje: "Aún no hay planes.\nToca + para crear uno.")
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == "showPlanForm",
              let destino = segue.destination as? PlanFormVC else { return }
        if let celda = sender as? UITableViewCell, let indexPath = tableView.indexPath(for: celda) {
            destino.plan = planes[indexPath.row]
        }
    }
}
