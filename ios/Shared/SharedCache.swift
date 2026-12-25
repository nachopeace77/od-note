import Foundation
import UIKit

/// Copia local en la carpeta compartida: la app la escribe y el widget la lee
/// (así el widget se ve aunque no haya internet en ese momento).
enum SharedCache {
    private static var folder: URL {
        let url = AppConfig.containerURL.appendingPathComponent("cache", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    private static var tasksURL: URL { folder.appendingPathComponent("tasks.json") }
    private static var settingsURL: URL { folder.appendingPathComponent("settings.json") }
    private static var bgURL: URL { folder.appendingPathComponent("fondo.jpg") }
    private static var logoURL: URL { folder.appendingPathComponent("logo.png") }

    private static let writeOptions: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]

    // MARK: Tareas y ajustes

    static func saveTasks(_ tasks: [ODTask]) {
        guard let data = try? JSONEncoder().encode(tasks) else { return }
        try? data.write(to: tasksURL, options: writeOptions)
    }

    static func loadTasks() -> [ODTask] {
        guard let data = try? Data(contentsOf: tasksURL) else { return [] }
        return (try? JSONDecoder().decode([ODTask].self, from: data)) ?? []
    }

    /// Cambia "hecha" en la copia local (para que el widget responda al instante).
    static func markDone(id: String, done: Bool) {
        var tasks = loadTasks()
        guard let i = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[i].done = done
        tasks[i].doneAt = done ? ODDate.isoNow() : nil
        saveTasks(tasks)
    }

    static func saveSettings(_ s: ODSettings) {
        guard let data = try? JSONEncoder().encode(s) else { return }
        try? data.write(to: settingsURL, options: writeOptions)
    }

    static func loadSettings() -> ODSettings {
        guard let data = try? Data(contentsOf: settingsURL),
              let s = try? JSONDecoder().decode(ODSettings.self, from: data) else { return ODSettings() }
        return s
    }

    static func clearAll() {
        try? FileManager.default.removeItem(at: folder)
        AppConfig.sharedDefaults.removeObject(forKey: "cachedBgPath")
        AppConfig.sharedDefaults.removeObject(forKey: "cachedLogoPath")
    }

    // MARK: Imágenes (fondo y logo, reducidos para que el widget no se quede sin memoria)

    static func backgroundImage() -> UIImage? { UIImage(contentsOfFile: bgURL.path) }
    static func logoImage() -> UIImage? { UIImage(contentsOfFile: logoURL.path) }

    /// Guarda una foto de fondo ya descargada (la reduce a un tamaño apto para el widget).
    static func storeBackground(_ data: Data, path: String) {
        guard let img = UIImage(data: data),
              let small = img.resized(maxSide: 1400).jpegData(compressionQuality: 0.85) else { return }
        try? small.write(to: bgURL, options: writeOptions)
        AppConfig.sharedDefaults.set(path, forKey: "cachedBgPath")
    }

    static func storeLogo(_ data: Data, path: String) {
        guard let img = UIImage(data: data), let small = img.resized(maxSide: 500).pngData() else { return }
        try? small.write(to: logoURL, options: writeOptions)
        AppConfig.sharedDefaults.set(path, forKey: "cachedLogoPath")
    }

    /// Descarga fondo y logo solo si cambiaron desde la última vez.
    static func syncImages(for s: ODSettings) async {
        let d = AppConfig.sharedDefaults
        if let p = s.bgPath {
            if d.string(forKey: "cachedBgPath") != p, let data = try? await API.download(p) {
                storeBackground(data, path: p)
            }
        } else {
            try? FileManager.default.removeItem(at: bgURL)
            d.removeObject(forKey: "cachedBgPath")
        }
        if let p = s.logoPath {
            // Los logos .svg no se pueden mostrar en iOS sin librerías extra: se ignoran.
            if !p.lowercased().hasSuffix(".svg"), d.string(forKey: "cachedLogoPath") != p,
               let data = try? await API.download(p) {
                storeLogo(data, path: p)
            }
        } else {
            try? FileManager.default.removeItem(at: logoURL)
            d.removeObject(forKey: "cachedLogoPath")
        }
    }
}

extension UIImage {
    /// Reduce la imagen para que su lado más largo mida como mucho `maxSide` píxeles.
    func resized(maxSide: CGFloat) -> UIImage {
        let w = size.width * scale, h = size.height * scale
        let k = min(1, maxSide / max(w, h))
        let target = CGSize(width: (w * k).rounded(), height: (h * k).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }

    /// Recorta y escala para llenar exactamente `size` (como "cover" en la web).
    func filling(_ size: CGSize) -> UIImage {
        guard size.width > 0, size.height > 0 else { return self }
        let k = max(size.width / self.size.width, size.height / self.size.height)
        let drawn = CGSize(width: self.size.width * k, height: self.size.height * k)
        let origin = CGPoint(x: (size.width - drawn.width) / 2, y: (size.height - drawn.height) / 2)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            draw(in: CGRect(origin: origin, size: drawn))
        }
    }
}
