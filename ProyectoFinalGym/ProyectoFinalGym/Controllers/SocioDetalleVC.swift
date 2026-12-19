import UIKit

/// Detalle del socio: estado de su suscripción y su carnet con código QR (contiene el DNI).
class SocioDetalleVC: UIViewController {

    @IBOutlet weak var nombreLabel: UILabel!
    @IBOutlet weak var dniLabel: UILabel!
    @IBOutlet weak var planLabel: UILabel!
    @IBOutlet weak var venceLabel: UILabel!
    @IBOutlet weak var estadoLabel: UILabel!
    @IBOutlet weak var qrImageView: UIImageView!

    var socio: Socio?

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "Detalle del socio"
        nombreLabel.font = .boldSystemFont(ofSize: 22)
        for label in [nombreLabel, dniLabel, planLabel, venceLabel, estadoLabel] {
            label?.adjustsFontSizeToFitWidth = true
            label?.minimumScaleFactor = 0.6
        }
        qrImageView.contentMode = .scaleAspectFit
    }

    /// Se refresca al volver del formulario de edición o de renovar.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        actualizar()
    }

    private func actualizar() {
        guard let socio = socio else { return }
        nombreLabel.text = socio.nombreCompleto
        dniLabel.text = "DNI: \(socio.dni)"

        if let s = socio.ultimaSuscripcion {
            planLabel.text = "Plan: \(s.plan?.nombre ?? "—")"
            venceLabel.text = "Vence el: \(Formato.fecha.string(from: s.fechaVencimiento))"
            estadoLabel.text = "Estado: \(s.estado.rawValue)"
            switch s.estado {
            case .vigente: estadoLabel.textColor = .systemGreen
            case .porVencer: estadoLabel.textColor = .systemOrange
            case .vencida: estadoLabel.textColor = .systemRed
            }
        } else {
            planLabel.text = "Plan: —"
            venceLabel.text = "Vence el: —"
            estadoLabel.text = "Estado: Sin suscripción"
            estadoLabel.textColor = .secondaryLabel
        }
        qrImageView.image = QRGenerator.imagen(para: socio.dni)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        switch segue.identifier {
        case "showSocioForm":
            (segue.destination as? SocioFormVC)?.socio = socio
        case "showRenovar":
            (segue.destination as? SuscripcionFormVC)?.socioInicial = socio
        default:
            break
        }
    }
}
