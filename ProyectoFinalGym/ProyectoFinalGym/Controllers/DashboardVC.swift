import UIKit
internal import CoreData

class DashboardVC: UIViewController {

    @IBOutlet weak var activosLabel: UILabel!
    @IBOutlet weak var porVencerLabel: UILabel!
    @IBOutlet weak var vencidosLabel: UILabel!
    @IBOutlet weak var ingresosLabel: UILabel!
    @IBOutlet weak var asistenciasLabel: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()
        // Botón de nube: sincronización manual con Firebase.
        let nube = UIBarButtonItem(image: UIImage(systemName: "icloud"), style: .plain,
                                   target: self, action: #selector(nubeTapped))
        nube.accessibilityLabel = "Sincronizar con Firebase"
        navigationItem.rightBarButtonItems = (navigationItem.rightBarButtonItems ?? []) + [nube]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        actualizar()
    }

    private func actualizar() {
        // Se toma la última suscripción de cada socio para no contar renovaciones dos veces.
        let ultimas = Suscripcion.ultimasPorSocio().filter { $0.socio?.activo == true }

        activosLabel.text = "\(ultimas.filter { $0.estado != .vencida }.count)"
        porVencerLabel.text = "\(ultimas.filter { $0.estado == .porVencer }.count)"
        vencidosLabel.text = "\(ultimas.filter { $0.estado == .vencida }.count)"

        let inicioMes = Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date()
        let pagos = DataStore.fetch(Pago.self, predicate: NSPredicate(format: "fecha >= %@", inicioMes as NSDate))
        ingresosLabel.text = Formato.moneda(pagos.reduce(0) { $0 + $1.monto })

        let inicioDia = Calendar.current.startOfDay(for: Date())
        let deHoy = DataStore.fetch(Asistencia.self, predicate: NSPredicate(format: "fecha >= %@", inicioDia as NSDate))
        asistenciasLabel.text = "\(deHoy.count)"
    }

    // MARK: - Firebase (API REST de Firestore)

    @objc private func nubeTapped() {
        guard FirebaseConfig.estaConfigurado else {
            return mostrarAlerta("Firebase sin configurar",
                                 "Falta el archivo GoogleService-Info.plist dentro de la carpeta del proyecto.")
        }
        let opciones = UIAlertController(title: "Firebase (Firestore REST)",
                                         message: "Proyecto: \(FirebaseConfig.proyectoId ?? "-")",
                                         preferredStyle: .actionSheet)
        opciones.addAction(UIAlertAction(title: "Subir todo a Firebase", style: .default) { [weak self] _ in
            self?.iniciarSincronizacion(subir: true)
        })
        opciones.addAction(UIAlertAction(title: "Descargar de Firebase", style: .default) { [weak self] _ in
            self?.iniciarSincronizacion(subir: false)
        })
        opciones.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        if let popover = opciones.popoverPresentationController {
            popover.barButtonItem = navigationItem.rightBarButtonItems?.last
        }
        present(opciones, animated: true)
    }

    private func iniciarSincronizacion(subir: Bool) {
        let espera = UIAlertController(title: "Sincronizando…", message: "Un momento, por favor.", preferredStyle: .alert)
        present(espera, animated: true) {
            Task {
                await self.sincronizar(subir: subir, espera: espera)
            }
        }
    }

    private func sincronizar(subir: Bool, espera: UIAlertController) async {
        var titulo = "Listo"
        var mensaje = ""
        do {
            if subir {
                let r = try await SyncService.shared.subirTodo()
                mensaje = "Se subieron \(r.subidos) registros y se eliminaron \(r.eliminados) de la nube que ya no existen en este equipo."
            } else {
                let r = try await SyncService.shared.descargarTodo()
                mensaje = "Nuevos: \(r.creados). Actualizados: \(r.actualizados). Omitidos: \(r.omitidos)."
                actualizar()
            }
        } catch {
            titulo = "No se pudo sincronizar"
            mensaje = error.localizedDescription
        }
        let tituloFinal = titulo
        let mensajeFinal = mensaje
        espera.dismiss(animated: true) { [weak self] in
            self?.mostrarAlerta(tituloFinal, mensajeFinal)
        }
    }
}
