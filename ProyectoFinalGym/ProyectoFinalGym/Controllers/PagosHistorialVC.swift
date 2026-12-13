import UIKit

/// Raíz de la pestaña "Pagos". El botón "Resumen" lleva al Dashboard.
class PagosHistorialVC: UITableViewController {

    private var pagos: [Pago] = []

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        pagos = DataStore.fetch(Pago.self, sort: [NSSortDescriptor(key: "fecha", ascending: false)])
        tableView.reloadData()
        tableView.mostrarVacio(pagos.isEmpty, mensaje: "Aún no hay pagos registrados.")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        pagos.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "PagoCell", for: indexPath)
        let pago = pagos[indexPath.row]
        let socio = pago.suscripcion?.socio?.nombreCompleto ?? "Sin socio"
        cell.textLabel?.text = "\(socio) — \(Formato.moneda(pago.monto))"
        cell.detailTextLabel?.text = "\(pago.metodo) · \(Formato.fecha.string(from: pago.fecha))"
        cell.detailTextLabel?.textColor = .secondaryLabel
        cell.selectionStyle = .none
        return cell
    }
}
