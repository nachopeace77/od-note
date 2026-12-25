import Foundation
import Supabase

/// Guarda la sesión de Supabase en la carpeta compartida (App Group),
/// para que el widget pueda marcar tareas sin abrir la app.
/// El archivo solo lo pueden leer la app y su widget (mismo equipo de firma).
struct SharedFileAuthStorage: AuthLocalStorage {
    private var folder: URL {
        let url = AppConfig.containerURL.appendingPathComponent("auth", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func file(_ key: String) -> URL {
        let safe = key.replacingOccurrences(of: "/", with: "_")
        return folder.appendingPathComponent(safe)
    }

    func store(key: String, value: Data) throws {
        try value.write(to: file(key), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    func retrieve(key: String) throws -> Data? {
        let url = file(key)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }

    func remove(key: String) throws {
        let url = file(key)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }
}

let supabase = SupabaseClient(
    supabaseURL: AppConfig.supabaseURL,
    supabaseKey: AppConfig.supabaseKey,
    options: SupabaseClientOptions(
        auth: .init(
            storage: SharedFileAuthStorage(),
            emitLocalSessionAsInitialSession: true
        )
    )
)

/// Todas las lecturas y escrituras a la base de datos (las usan la app y el widget).
enum API {
    static var userID: String? { supabase.auth.currentUser?.id.uuidString.lowercased() }

    static func fetchTasks() async throws -> [ODTask] {
        try await supabase.from("tasks").select().execute().value
    }

    static func save(_ task: ODTask) async throws {
        try await supabase.from("tasks").upsert(TaskPayload(task)).execute()
    }

    static func delete(id: String) async throws {
        try await supabase.from("tasks").delete().eq("id", value: id).execute()
    }

    static func delete(ids: [String]) async throws {
        guard !ids.isEmpty else { return }
        try await supabase.from("tasks").delete().in("id", values: ids).execute()
    }

    static func setDone(id: String, done: Bool) async throws {
        try await supabase.from("tasks")
            .update(DonePatch(done: done, done_at: done ? ODDate.isoNow() : nil))
            .eq("id", value: id)
            .execute()
    }

    static func fetchSettings() async throws -> ODSettings? {
        let rows: [ODSettings] = try await supabase.from("settings").select().limit(1).execute().value
        return rows.first
    }

    static func saveSettings(_ s: ODSettings) async throws {
        guard let uid = userID else { return }
        try await supabase.from("settings").upsert(SettingsRow(user_id: uid, dim: s.dim, bg_path: s.bgPath, logo_path: s.logoPath)).execute()
    }

    static func download(_ path: String) async throws -> Data {
        try await supabase.storage.from("media").download(path: path)
    }

    static func upload(_ data: Data, path: String, contentType: String) async throws {
        try await supabase.storage.from("media").upload(path, data: data, options: FileOptions(contentType: contentType))
    }

    static func removeFile(_ path: String) async {
        _ = try? await supabase.storage.from("media").remove(paths: [path])
    }
}

private struct DonePatch: Encodable {
    let done: Bool
    let done_at: String?
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(done, forKey: .done)
        try c.encode(done_at, forKey: .done_at) // null si se desmarca
    }
    enum CodingKeys: String, CodingKey { case done, done_at }
}

private struct SettingsRow: Encodable {
    let user_id: String
    let dim: Double
    let bg_path: String?
    let logo_path: String?
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(user_id, forKey: .user_id)
        try c.encode(dim, forKey: .dim)
        try c.encode(bg_path, forKey: .bg_path)
        try c.encode(logo_path, forKey: .logo_path)
    }
    enum CodingKeys: String, CodingKey { case user_id, dim, bg_path, logo_path }
}
