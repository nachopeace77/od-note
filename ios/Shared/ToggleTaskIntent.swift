import AppIntents
import Foundation
import WidgetKit

/// Lo que pasa al tocar el cuadrito en el widget: marca la tarea como hecha sin abrir la app.
struct ToggleTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Marcar tarea hecha"
    static var description = IntentDescription("Marca una nota de Unity Note como hecha.")
    static var isDiscoverable: Bool = false

    @Parameter(title: "Tarea")
    var taskID: String

    init() {}
    init(taskID: String) { self.taskID = taskID }

    func perform() async throws -> some IntentResult {
        // 1. Al instante en la copia local, para que el widget se actualice enseguida.
        SharedCache.markDone(id: taskID, done: true)
        DueNotifications.cancel(taskID: taskID)
        // 2. En la base de datos. Si no hay internet, queda pendiente y se envía después.
        do {
            try await API.setDone(id: taskID, done: true)
        } catch {
            PendingDone.add(taskID)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
        return .result()
    }
}

/// Tareas marcadas en el widget sin conexión: se envían en cuanto hay internet.
enum PendingDone {
    private static let key = "pendingDone"

    static var ids: Set<String> {
        Set(AppConfig.sharedDefaults.stringArray(forKey: key) ?? [])
    }

    static func add(_ id: String) {
        var s = ids
        s.insert(id)
        AppConfig.sharedDefaults.set(Array(s), forKey: key)
    }

    static func remove(_ id: String) {
        var s = ids
        s.remove(id)
        AppConfig.sharedDefaults.set(Array(s), forKey: key)
    }

    /// Intenta enviar las pendientes. Devuelve las que siguen sin enviarse.
    @discardableResult
    static func flush() async -> Set<String> {
        for id in ids {
            if (try? await API.setDone(id: id, done: true)) != nil { remove(id) }
        }
        return ids
    }

    /// Aplica las pendientes a una lista recién descargada.
    static func apply(to tasks: [ODTask]) -> [ODTask] {
        let p = ids
        guard !p.isEmpty else { return tasks }
        return tasks.map { t in
            guard p.contains(t.id), !t.done else { return t }
            var c = t
            c.done = true
            c.doneAt = ODDate.isoNow()
            return c
        }
    }
}
