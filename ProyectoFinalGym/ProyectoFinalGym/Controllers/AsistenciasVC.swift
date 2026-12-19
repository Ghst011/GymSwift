import UIKit

/// Lista de asistencias registradas por el check-in (las más recientes primero).
class AsistenciasVC: UITableViewController {

    private var asistencias: [Asistencia] = []

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.title = "Asistencias"
        asistencias = DataStore.fetch(Asistencia.self, sort: [NSSortDescriptor(key: "fecha", ascending: false)])
        tableView.reloadData()
        tableView.mostrarVacio(asistencias.isEmpty, mensaje: "Aún no hay asistencias registradas.")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        asistencias.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "AsistenciaCell", for: indexPath)
        let a = asistencias[indexPath.row]
        cell.textLabel?.text = a.socio?.nombreCompleto ?? "Socio eliminado"
        cell.detailTextLabel?.text = "\(Formato.fechaHora.string(from: a.fecha)) · \(a.resultado)"
        cell.detailTextLabel?.textColor = a.resultado == EstadoSuscripcion.porVencer.rawValue ? .systemOrange : .secondaryLabel
        cell.selectionStyle = .none
        return cell
    }
}
