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

    // MARK: - Check-in (Avance 3)

    @IBAction func checkInTapped(_ sender: Any) {
        mostrarAlerta("Check-in", "La pantalla de check-in se conecta en el Avance 3.")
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
        confirmarEliminacion("Se eliminará a \(socio.nombreCompleto) junto con sus suscripciones y pagos.") { [weak self] in
            DataStore.context.delete(socio)
            do {
                try DataStore.save()
            } catch {
                self?.mostrarError(error)
            }
            self?.cargarSocios()
        }
    }

    // MARK: - Segue

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == "showSocioForm",
              let destino = segue.destination as? SocioFormVC else { return }
        if let celda = sender as? UITableViewCell, let indexPath = tableView.indexPath(for: celda) {
            destino.socio = socios[indexPath.row]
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
