import UIKit
internal import CoreData
import UserNotifications

/// Notificaciones locales: avisa cuando una suscripción está por vencer.
/// Los ajustes (activar y días de anticipación) se guardan en UserDefaults.
final class AvisosService: NSObject, UNUserNotificationCenterDelegate {

    static let shared = AvisosService()

    private static let claveActivos = "avisos.activos"
    private static let claveDias = "avisos.dias"
    private static let prefijo = "vencimiento-"
    static let opcionesDias = [1, 3, 7]

    /// Por defecto los avisos están activados.
    var activos: Bool {
        get { UserDefaults.standard.object(forKey: Self.claveActivos) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: Self.claveActivos) }
    }

    /// Días de anticipación: 1, 3 o 7 (por defecto 3).
    var dias: Int {
        get {
            let guardado = UserDefaults.standard.integer(forKey: Self.claveDias)
            return Self.opcionesDias.contains(guardado) ? guardado : 3
        }
        set { UserDefaults.standard.set(newValue, forKey: Self.claveDias) }
    }

    // MARK: - Arranque

    /// Se llama una vez al abrir la app.
    func iniciar() {
        UNUserNotificationCenter.current().delegate = self
        // Cada vez que se guarda algo en Core Data (nueva suscripción, renovación, etc.) se reprograman los avisos.
        NotificationCenter.default.addObserver(self, selector: #selector(contextoGuardado),
                                               name: .NSManagedObjectContextDidSave, object: nil)
        if activos {
            Task {
                if await solicitarPermiso() { reprogramar() }
            }
        }
    }

    @objc private func contextoGuardado() {
        reprogramar()
    }

    // MARK: - Permiso

    /// Pide permiso (solo muestra la alerta del sistema la primera vez).
    func solicitarPermiso() async -> Bool {
        let centro = UNUserNotificationCenter.current()
        return (try? await centro.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func permisoDenegado() async -> Bool {
        let ajustes = await UNUserNotificationCenter.current().notificationSettings()
        return ajustes.authorizationStatus == .denied
    }

    // MARK: - Programación

    /// Borra los avisos pendientes y vuelve a crearlos según los ajustes y las suscripciones actuales.
    func reprogramar() {
        Task {
            let centro = UNUserNotificationCenter.current()
            let pendientes = await centro.pendingNotificationRequests()
            let ids = pendientes.map { $0.identifier }.filter { $0.hasPrefix(Self.prefijo) }
            centro.removePendingNotificationRequests(withIdentifiers: ids)
            guard activos else { return }
            await programar()
        }
    }

    private func programar() async {
        let centro = UNUserNotificationCenter.current()
        let cal = Calendar.current
        let ahora = Date()
        let anticipacion = dias

        var pendientes: [(fecha: Date, suscripcion: Suscripcion)] = []
        for s in Suscripcion.ultimasPorSocio() where s.socio?.activo == true {
            guard let dia = cal.date(byAdding: .day, value: -anticipacion, to: s.fechaVencimiento),
                  let aviso = cal.date(bySettingHour: 9, minute: 0, second: 0, of: dia),
                  aviso > ahora else { continue }
            pendientes.append((aviso, s))
        }
        pendientes.sort { $0.fecha < $1.fecha }

        // iOS permite como máximo 64 notificaciones pendientes por app.
        for (fecha, s) in pendientes.prefix(60) {
            let contenido = UNMutableNotificationContent()
            contenido.title = "Suscripción por vencer"
            let cuando = anticipacion == 1 ? "mañana" : "en \(anticipacion) días"
            contenido.body = "\(s.socio?.nombreCompleto ?? "Un socio"): su plan \(s.plan?.nombre ?? "") vence \(cuando) (\(Formato.fecha.string(from: s.fechaVencimiento)))."
            contenido.sound = .default

            let componentes = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fecha)
            let disparador = UNCalendarNotificationTrigger(dateMatching: componentes, repeats: false)
            let pedido = UNNotificationRequest(identifier: Self.prefijo + s.id.uuidString,
                                               content: contenido, trigger: disparador)
            try? await centro.add(pedido)
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    /// Muestra el aviso aunque la app esté abierta.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
