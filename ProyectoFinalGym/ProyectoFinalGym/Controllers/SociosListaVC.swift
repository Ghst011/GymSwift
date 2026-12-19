import UIKit
internal import CoreData

class SociosListaVC: UITableViewController, UISearchBarDelegate {

    private var socios: [Socio] = []
    private var textoBusqueda = ""

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarSocios()
    }

    private func cargarSocios() {
        var predicate: NSPredicate?
        if !textoBusqueda.isEmpty {
            predicate = NSPredicate(format: "nombres CONTAINS[cd] %@ OR apellidos CONTAINS[cd] %@ OR dni CONTAINS[cd] %@",
                                    textoBusqueda, textoBusqueda, textoBusqueda)
        }
        let orden = [NSSortDescriptor(key: "apellidos", ascending: true, selector: #selector(NSString.localizedCaseInsensitiveCompare(_:))),
                     NSSortDescriptor(key: "nombres", ascending: true, selector: #selector(NSString.localizedCaseInsensitiveCompare(_:)))]
        socios = DataStore.fetch(Socio.self, predicate: predicate, sort: orden)
        tableView.reloadData()
        tableView.mostrarVacio(socios.isEmpty,
                               mensaje: textoBusqueda.isEmpty ? "Aún no hay socios.\nToca + para agregar uno."
                                                              : "Sin resultados.")
    }

    // MARK: - Check-in

    /// El segue `showCheckIn` está dibujado en el storyboard como segue manual.
    @IBAction func checkInTapped(_ sender: Any) {
        performSegue(withIdentifier: "showCheckIn", sender: self)
    }

    // MARK: - Tabla

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        socios.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SocioCell", for: indexPath)
        let socio = socios[indexPath.row]
        cell.textLabel?.text = socio.nombreCompleto
        cell.detailTextLabel?.text = "DNI: \(socio.dni)" + (socio.activo ? "" : " · Inactivo")
        cell.detailTextLabel?.textColor = .secondaryLabel
        return cell
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle,
                            forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let socio = socios[indexPath.row]
        confirmarEliminacion("Se eliminará a \(socio.nombreCompleto) junto con sus suscripciones, pagos y asistencias.") { [weak self] in
            DataStore.context.delete(socio)
            do {
                try DataStore.save()
            } catch {
                self?.mostrarError(error)
            }
            self?.cargarSocios()
        }
    }

    // MARK: - Segues

    private func socioSeleccionado(desde sender: Any?) -> Socio? {
        guard let celda = sender as? UITableViewCell, let indexPath = tableView.indexPath(for: celda) else { return nil }
        return socios[indexPath.row]
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        switch segue.identifier {
        case "showSocioDetalle":
            (segue.destination as? SocioDetalleVC)?.socio = socioSeleccionado(desde: sender)
        case "showSocioForm":
            // Desde el botón + el sender no es una celda: socio nuevo.
            (segue.destination as? SocioFormVC)?.socio = socioSeleccionado(desde: sender)
        default:
            break
        }
    }

    // MARK: - UISearchBarDelegate

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        textoBusqueda = searchText.recortado
        cargarSocios()
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}
