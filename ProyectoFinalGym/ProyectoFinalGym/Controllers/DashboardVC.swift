import UIKit
internal import CoreData

class DashboardVC: UIViewController {

    @IBOutlet weak var activosLabel: UILabel!
    @IBOutlet weak var porVencerLabel: UILabel!
    @IBOutlet weak var vencidosLabel: UILabel!
    @IBOutlet weak var ingresosLabel: UILabel!

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        actualizar()
    }

    private func actualizar() {
        // Se toma la última suscripción de cada socio para no contar renovaciones dos veces.
        var ultimaPorSocio: [NSManagedObjectID: Suscripcion] = [:]
        for s in DataStore.fetch(Suscripcion.self) {
            guard let socio = s.socio else { continue }
            if let actual = ultimaPorSocio[socio.objectID], actual.fechaVencimiento >= s.fechaVencimiento { continue }
            ultimaPorSocio[socio.objectID] = s
        }
        let ultimas = Array(ultimaPorSocio.values).filter { $0.socio?.activo == true }

        activosLabel.text = "\(ultimas.filter { $0.estado != .vencida }.count)"
        porVencerLabel.text = "\(ultimas.filter { $0.estado == .porVencer }.count)"
        vencidosLabel.text = "\(ultimas.filter { $0.estado == .vencida }.count)"

        let inicioMes = Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date()
        let pagos = DataStore.fetch(Pago.self, predicate: NSPredicate(format: "fecha >= %@", inicioMes as NSDate))
        ingresosLabel.text = Formato.moneda(pagos.reduce(0) { $0 + $1.monto })
    }
}
