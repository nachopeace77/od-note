import Foundation

/// Configuración común de la app y del widget.
/// La clave de Supabase es la PUBLICABLE (pensada para ir en el código). Nunca pongas aquí la service_role.
enum AppConfig {
    static let supabaseURL = URL(string: "https://kkaeqbldzbuvysqfllch.supabase.co")!
    static let supabaseKey = "sb_publishable_TgwlKvV4nSaTGTHekdfNEw_jojN_px0"
    static let webURL = URL(string: "https://nachopeace77.github.io/od-note/")!

    /// Identificador base de la app (sin el ".widget" del widget).
    static var baseBundleID: String {
        let id = Bundle.main.bundleIdentifier ?? "com.nachopeace77.odnote"
        return id.hasSuffix(".widget") ? String(id.dropLast(".widget".count)) : id
    }

    /// App Group compartido entre la app y el widget: "group.<identificador de la app>".
    static var appGroupID: String { "group." + baseBundleID }

    /// Carpeta compartida (App Group). Si el App Group no está configurado, usa una carpeta local.
    static var containerURL: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return url
        }
        let fallback = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static let widgetKind = "ODNoteWidget"
}
