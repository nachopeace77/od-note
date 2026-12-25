import Foundation
import UserNotifications

/// Avisos locales de entrega: "Mañana debes entregar…", "Hoy debes entregar…", "Atrasada: debías entregar…".
/// Se recalculan cada vez que cambian las tareas. No necesitan servidor ni la cuenta de pago de Apple.
enum DueNotifications {
    private static let prefix = "od-due-"
    private static let hourKey = "notifyHour"
    private static let minuteKey = "notifyMinute"
    private static let enabledKey = "notifyEnabled"

    static var enabled: Bool {
        get { AppConfig.sharedDefaults.object(forKey: enabledKey) as? Bool ?? true }
        set { AppConfig.sharedDefaults.set(newValue, forKey: enabledKey) }
    }

    /// Hora del aviso (por defecto 9:00).
    static var time: DateComponents {
        get {
            let d = AppConfig.sharedDefaults
            return DateComponents(hour: d.object(forKey: hourKey) as? Int ?? 9,
                                  minute: d.object(forKey: minuteKey) as? Int ?? 0)
        }
        set {
            AppConfig.sharedDefaults.set(newValue.hour ?? 9, forKey: hourKey)
            AppConfig.sharedDefaults.set(newValue.minute ?? 0, forKey: minuteKey)
        }
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(_ tasks: [ODTask]) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })

        guard enabled else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let cal = Calendar.current
        let now = Date()
        var requests: [(fire: Date, request: UNNotificationRequest)] = []

        for t in ODTask.sortedOpen(tasks) {
            guard let due = t.due, let dueDate = ODDate.date(from: due) else { continue }
            let service = t.workKind.map { " (\($0.name))" } ?? ""
            let plan: [(offset: Int, title: String, tag: String)] = [
                (-1, "Mañana debes entregar", "manana"),
                (0, "Hoy debes entregar", "hoy"),
                (1, "Atrasada: debías entregar ayer", "atrasada"),
            ]
            for p in plan {
                guard let day = cal.date(byAdding: .day, value: p.offset, to: dueDate) else { continue }
                var comps = cal.dateComponents([.year, .month, .day], from: day)
                comps.hour = time.hour
                comps.minute = time.minute
                guard let fire = cal.date(from: comps), fire > now else { continue }

                let content = UNMutableNotificationContent()
                content.title = p.title
                content.body = t.text + service
                content.sound = .default
                content.threadIdentifier = "entregas"
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                requests.append((fire, UNNotificationRequest(identifier: "\(prefix)\(t.id)-\(p.tag)", content: content, trigger: trigger)))
            }
        }

        // iOS guarda como máximo 64 avisos pendientes por app: se programan los más próximos.
        for r in requests.sorted(by: { $0.fire < $1.fire }).prefix(60) {
            try? await center.add(r.request)
        }
    }

    /// Quita los avisos de una tarea (por ejemplo, al marcarla hecha desde el widget).
    static func cancel(taskID: String) {
        let ids = ["manana", "hoy", "atrasada"].map { "\(prefix)\(taskID)-\($0)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }
}
