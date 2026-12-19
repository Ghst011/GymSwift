import UIKit

/// Ajustes de las notificaciones locales y lista de suscripciones por vencer.
class AvisosVC: UIViewController, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet weak var avisosSwitch: UISwitch!
    @IBOutlet weak var anticipacionControl: UISegmentedControl!
    @IBOutlet weak var tableView: UITableView!

    private let servicio = AvisosService.shared
    private var porVencer: [Suscripcion] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "Avisos"
        tableView.dataSource = self
        tableView.delegate = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        avisosSwitch.isOn = servicio.activos
        anticipacionControl.selectedSegmentIndex = AvisosService.opcionesDias.firstIndex(of: servicio.dias) ?? 1
        cargarLista()

        // Si el usuario negó el permiso en Ajustes, el interruptor no debe aparecer activado.
        Task {
            if await servicio.permisoDenegado() && servicio.activos {
                servicio.activos = false
                avisosSwitch.setOn(false, animated: false)
            }
        }
    }

    private func cargarLista() {
        let limite = servicio.dias
        porVencer = Suscripcion.ultimasPorSocio()
            .filter { $0.socio?.activo == true && $0.estado != .vencida && $0.diasRestantes <= limite }
            .sorted { $0.fechaVencimiento < $1.fechaVencimiento }
        tableView.reloadData()
        tableView.mostrarVacio(porVencer.isEmpty,
                               mensaje: "Ninguna suscripción vence en los próximos \(limite) día(s).")
    }

    // MARK: - Acciones

    @IBAction func avisosCambiados(_ sender: UISwitch) {
        if sender.isOn {
            Task {
                if await servicio.solicitarPermiso() {
                    servicio.activos = true
                    servicio.reprogramar()
                } else {
                    servicio.activos = false
                    sender.setOn(false, animated: true)
                    mostrarAlerta("Notificaciones desactivadas",
                                  "Actívalas en Ajustes > Notificaciones para recibir los avisos.")
                }
            }
        } else {
            servicio.activos = false
            servicio.reprogramar()
        }
    }

    @IBAction func anticipacionCambiada(_ sender: UISegmentedControl) {
        servicio.dias = AvisosService.opcionesDias[sender.selectedSegmentIndex]
        servicio.reprogramar()
        cargarLista()
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        porVencer.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "AvisoCell", for: indexPath)
        let s = porVencer[indexPath.row]
        let dias = s.diasRestantes
        let cuando = dias == 0 ? "Vence hoy" : (dias == 1 ? "Vence mañana" : "Vence en \(dias) días")
        cell.textLabel?.text = s.socio?.nombreCompleto ?? "Sin socio"
        cell.detailTextLabel?.text = "\(cuando) · \(Formato.fecha.string(from: s.fechaVencimiento)) · \(s.plan?.nombre ?? "—")"
        cell.detailTextLabel?.textColor = .systemOrange
        cell.selectionStyle = .none
        return cell
    }
}
