import BackgroundTasks
import Foundation
import Observation
import PhotosUI
import Supabase
import SwiftUI
import UIKit
import WidgetKit

@MainActor
@Observable
final class AppModel {
    enum Phase { case loading, signedOut, signedIn }

    var phase: Phase = .loading
    var userID: String?
    var tasks: [String: ODTask] = [:]
    var settings = ODSettings()
    var background: UIImage?
    var logo: UIImage?
    var message: String?
    var filter: Work?
    var busy = false

    private var loadedBgPath: String?
    private var loadedLogoPath: String?
    private var channel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var dimTask: Task<Void, Never>?
    private var syncTask: Task<Void, Never>?

    // MARK: Listas para la pantalla

    var allTasks: [ODTask] { Array(tasks.values) }

    var filtered: [ODTask] {
        guard let f = filter else { return allTasks }
        return allTasks.filter { $0.work == f.rawValue }
    }

    var openTasks: [ODTask] { ODTask.sortedOpen(filtered) }

    var doneTasks: [ODTask] {
        filtered.filter(\.done).sorted { ($0.doneAt ?? "") > ($1.doneAt ?? "") }
    }

    /// Avisos de arriba: atrasadas, hoy y mañana.
    var alerts: [ODTask] {
        allTasks.filter { !$0.done && ($0.daysToDue ?? 99) <= 1 }.sorted { ($0.due ?? "") < ($1.due ?? "") }
    }

    var usedWorks: [Work] {
        let used = Set(allTasks.compactMap(\.work))
        return Work.allCases.filter { used.contains($0.rawValue) }
    }

    // MARK: Sesión

    func observeAuth() async {
        for await change in supabase.auth.authStateChanges {
            // Si la sesión guardada caducó, Supabase la renueva sola; si no puede, llega "sin sesión".
            let uid = change.session?.user.id.uuidString.lowercased()
            if let uid, uid != userID {
                userID = uid
                phase = .signedIn
                Task { await start() }
            } else if uid == nil {
                let wasSignedIn = userID != nil
                userID = nil
                if wasSignedIn { await stop() }
                phase = .signedOut
            }
        }
    }

    func signIn(email: String, password: String) async -> String? {
        do {
            try await supabase.auth.signIn(email: email, password: password)
            return nil
        } catch {
            return Self.friendly(error)
        }
    }

    func signUp(email: String, password: String) async -> String? {
        do {
            let r = try await supabase.auth.signUp(email: email, password: password, redirectTo: AppConfig.webURL)
            if r.session == nil {
                return "Listo. Revisa tu correo y toca el enlace de confirmación, luego entra aquí."
            }
            return nil
        } catch {
            return Self.friendly(error)
        }
    }

    func signOut() async {
        try? await supabase.auth.signOut(scope: .local) // solo cierra sesión en este iPhone/iPad
    }

    static func friendly(_ error: Error) -> String {
        let text = error.localizedDescription
        if text.localizedCaseInsensitiveContains("Invalid login credentials") { return "Correo o contraseña incorrectos." }
        if text.localizedCaseInsensitiveContains("Email not confirmed") { return "Primero confirma tu correo con el enlace que te enviamos." }
        if (error as? URLError) != nil { return "Sin conexión a internet." }
        return text
    }

    // MARK: Carga y tiempo real

    private func start() async {
        // Lo último guardado se ve al instante, aunque no haya internet.
        let cached = SharedCache.loadTasks()
        if tasks.isEmpty, !cached.isEmpty { tasks = Dictionary(cached.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a }) }
        settings = SharedCache.loadSettings()
        if background == nil { background = SharedCache.backgroundImage() }
        if logo == nil { logo = SharedCache.logoImage() }

        await refresh()
        await startRealtime()
        if await DueNotifications.requestPermission() { scheduleSideEffects() }
    }

    private func stop() async {
        realtimeTask?.cancel()
        realtimeTask = nil
        if let channel { await supabase.removeChannel(channel) }
        channel = nil
        tasks = [:]
        settings = ODSettings()
        background = nil
        logo = nil
        loadedBgPath = nil
        loadedLogoPath = nil
        filter = nil
        SharedCache.clearAll()
        await DueNotifications.reschedule([])
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Vuelve a descargar todo (al abrir la app, al volver a ella y cuando llega un cambio).
    func refresh() async {
        guard userID != nil else { return }
        await refreshTasks()
        await refreshSettings()
    }

    func refreshTasks() async {
        await PendingDone.flush()
        do {
            let list = PendingDone.apply(to: try await API.fetchTasks())
            tasks = Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            if message == "No se pudieron cargar las tareas." { message = nil }
            scheduleSideEffects()
        } catch {
            if !(error is CancellationError) { message = "No se pudieron cargar las tareas." }
        }
    }

    func refreshSettings() async {
        guard let s = try? await API.fetchSettings() else { return }
        settings = s
        SharedCache.saveSettings(s)
        await loadImages()
        WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
    }

    private func loadImages() async {
        if let p = settings.bgPath {
            if p != loadedBgPath, let data = try? await API.download(p) {
                background = UIImage(data: data)?.resized(maxSide: 2400)
                SharedCache.storeBackground(data, path: p)
                loadedBgPath = p
            }
        } else {
            background = nil
            loadedBgPath = nil
        }
        if let p = settings.logoPath, !p.lowercased().hasSuffix(".svg") {
            if p != loadedLogoPath, let data = try? await API.download(p) {
                logo = UIImage(data: data)
                SharedCache.storeLogo(data, path: p)
                loadedLogoPath = p
            }
        } else {
            logo = nil
            loadedLogoPath = nil
        }
        await SharedCache.syncImages(for: settings)
    }

    private func startRealtime() async {
        guard channel == nil, let uid = userID else { return }
        let ch = supabase.channel("od-ios-\(uid)")
        let taskChanges = ch.postgresChange(AnyAction.self, schema: "public", table: "tasks")
        let settingChanges = ch.postgresChange(AnyAction.self, schema: "public", table: "settings")
        channel = ch
        try? await ch.subscribeWithError()
        let model = self
        realtimeTask = Task {
            await withTaskGroup(of: Void.self) { group in
                group.addTask { for await _ in taskChanges { await model.refreshTasks() } }
                group.addTask { for await _ in settingChanges { await model.refreshSettings() } }
            }
        }
    }

    /// Después de cada cambio: copia para el widget, recarga del widget y avisos de entrega.
    private func scheduleSideEffects() {
        syncTask?.cancel()
        let snapshot = allTasks
        syncTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            SharedCache.saveTasks(snapshot)
            WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
            await DueNotifications.reschedule(snapshot)
        }
    }

    // MARK: Cambios en tareas

    func save(_ task: ODTask) {
        tasks[task.id] = task
        scheduleSideEffects()
        Task {
            do { try await API.save(task) } catch { message = "No se pudo guardar: \(Self.friendly(error))" }
        }
    }

    func add(text: String, work: Work?, prio: Prio?, due: Date?) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        save(ODTask(text: String(clean.prefix(200)), work: work, prio: prio, due: due.map(ODDate.string(from:))))
    }

    func toggleDone(_ task: ODTask) {
        var t = task
        t.done.toggle()
        t.doneAt = t.done ? ODDate.isoNow() : nil
        PendingDone.remove(t.id)
        save(t)
    }

    func toggleStep(_ task: ODTask, _ step: Step) {
        var t = task
        t.steps[step].toggle()
        save(t)
    }

    func delete(_ task: ODTask) {
        tasks[task.id] = nil
        scheduleSideEffects()
        Task {
            do { try await API.delete(id: task.id) } catch { message = "No se pudo borrar." }
        }
    }

    func clearDone() {
        let ids = allTasks.filter(\.done).map(\.id)
        ids.forEach { tasks[$0] = nil }
        scheduleSideEffects()
        Task {
            do { try await API.delete(ids: ids) } catch { message = "No se pudieron borrar las hechas." }
        }
    }

    // MARK: Fondo, logo y oscurecer

    func setDim(_ value: Double) {
        settings.dim = value
        dimTask?.cancel()
        dimTask = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            SharedCache.saveSettings(settings)
            WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
            do { try await API.saveSettings(settings) } catch { message = "No se pudo guardar el fondo." }
        }
    }

    enum ImageKind { case background, logo }

    func upload(_ item: PhotosPickerItem, as kind: ImageKind) async {
        guard let uid = userID else { return }
        busy = true
        defer { busy = false }
        let label = kind == .background ? "la foto" : "el logo"
        message = "Subiendo \(label)…"
        do {
            guard let raw = try await item.loadTransferable(type: Data.self), let img = UIImage(data: raw) else {
                message = "No se pudo leer \(label)."
                return
            }
            let isBg = kind == .background
            let small = img.resized(maxSide: isBg ? 2400 : 600)
            guard let data = isBg ? small.jpegData(compressionQuality: 0.86) : small.pngData() else { return }
            let ms = Int(Date().timeIntervalSince1970 * 1000)
            let path = "\(uid)/\(isBg ? "fondo" : "logo")-\(ms).\(isBg ? "jpg" : "png")"
            try await API.upload(data, path: path, contentType: isBg ? "image/jpeg" : "image/png")

            let old = isBg ? settings.bgPath : settings.logoPath
            if isBg {
                settings.bgPath = path
                background = small
                loadedBgPath = path
                SharedCache.storeBackground(data, path: path)
            } else {
                settings.logoPath = path
                logo = small
                loadedLogoPath = path
                SharedCache.storeLogo(data, path: path)
            }
            SharedCache.saveSettings(settings)
            try await API.saveSettings(settings)
            WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
            message = nil
            if let old { await API.removeFile(old) }
        } catch {
            message = "No se pudo subir \(label): \(Self.friendly(error))"
        }
    }

    func removeImage(_ kind: ImageKind) async {
        let old: String?
        if kind == .background {
            old = settings.bgPath
            settings.bgPath = nil
            background = nil
            loadedBgPath = nil
        } else {
            old = settings.logoPath
            settings.logoPath = nil
            logo = nil
            loadedLogoPath = nil
        }
        SharedCache.saveSettings(settings)
        await SharedCache.syncImages(for: settings)
        WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
        do { try await API.saveSettings(settings) } catch { message = "No se pudo guardar el cambio." }
        if let old { await API.removeFile(old) }
    }

    // MARK: Copia de seguridad

    func backupFile() -> URL? {
        struct Backup: Encodable { let app: String; let fecha: String; let tareas: [ODTask] }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? enc.encode(Backup(app: "Unity Note", fecha: ODDate.isoNow(), tareas: allTasks)) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("unity-note-copia-\(ODDate.string(from: .now)).json")
        try? data.write(to: url)
        return url
    }
}

// MARK: - Actualización en segundo plano

/// iOS despierta la app de vez en cuando (unas pocas veces al día, según tu uso)
/// para traer tareas nuevas, actualizar el widget y reprogramar los avisos.
enum BackgroundRefresh {
    static var identifier: String { (Bundle.main.bundleIdentifier ?? "odnote") + ".refresh" }

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    static func run() async {
        schedule()
        guard supabase.auth.currentSession != nil else { return }
        await PendingDone.flush()
        if let tasks = try? await API.fetchTasks() {
            let list = PendingDone.apply(to: tasks)
            SharedCache.saveTasks(list)
            await DueNotifications.reschedule(list)
        }
        if let s = try? await API.fetchSettings() {
            SharedCache.saveSettings(s)
            await SharedCache.syncImages(for: s)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
    }
}
