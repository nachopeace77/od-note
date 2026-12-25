import Foundation
import SwiftUI

// MARK: - Catálogo (igual que la web)

enum Work: String, CaseIterable, Identifiable, Codable {
    case completo, mezcla, mezmaster, mstd, stems, beat, grabacion
    var id: String { rawValue }

    var name: String {
        switch self {
        case .completo: "Tema Completo"
        case .mezcla: "Mezcla"
        case .mezmaster: "Mezcla & Mastering"
        case .mstd: "Mastering Estándar"
        case .stems: "Mastering por Stems"
        case .beat: "Beat / Instrumental"
        case .grabacion: "Grabación"
        }
    }

    var color: Color {
        switch self {
        case .completo: Color(hex: 0xff6b4a)
        case .mezcla: Color(hex: 0x5fb0ff)
        case .mezmaster: Color(hex: 0xb89cff)
        case .mstd: Color(hex: 0xffa94d)
        case .stems: Color(hex: 0xf5c542)
        case .beat: Color(hex: 0x5ee08a)
        case .grabacion: Color(hex: 0xff8fc7)
        }
    }
}

enum Prio: String, CaseIterable, Identifiable, Codable {
    case alta, media, baja
    var id: String { rawValue }
    var name: String {
        switch self {
        case .alta: "Alta"
        case .media: "Media"
        case .baja: "Baja"
        }
    }
    var rank: Int { switch self { case .alta: 0; case .media: 1; case .baja: 2 } }
    var color: Color {
        switch self {
        case .alta: Color(hex: 0xff5c5c)
        case .media: Color(hex: 0xffb340)
        case .baja: Color(hex: 0xa8b0b8)
        }
    }
}

enum Step: String, CaseIterable, Identifiable {
    case beat, grabacion, mezcla, mastering
    var id: String { rawValue }
    var name: String {
        switch self {
        case .beat: "Beat"
        case .grabacion: "Grabación"
        case .mezcla: "Mezcla"
        case .mastering: "Mastering"
        }
    }
}

// MARK: - Tarea

struct TaskSteps: Codable, Hashable {
    var beat = false, grabacion = false, mezcla = false, mastering = false

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        beat = (try? c.decodeIfPresent(Bool.self, forKey: .beat)) ?? false
        grabacion = (try? c.decodeIfPresent(Bool.self, forKey: .grabacion)) ?? false
        mezcla = (try? c.decodeIfPresent(Bool.self, forKey: .mezcla)) ?? false
        mastering = (try? c.decodeIfPresent(Bool.self, forKey: .mastering)) ?? false
    }

    subscript(step: Step) -> Bool {
        get {
            switch step {
            case .beat: beat
            case .grabacion: grabacion
            case .mezcla: mezcla
            case .mastering: mastering
            }
        }
        set {
            switch step {
            case .beat: beat = newValue
            case .grabacion: grabacion = newValue
            case .mezcla: mezcla = newValue
            case .mastering: mastering = newValue
            }
        }
    }

    var doneCount: Int { Step.allCases.filter { self[$0] }.count }
}

struct ODTask: Codable, Identifiable, Hashable {
    var id: String
    var text: String
    var work: String?
    var steps: TaskSteps
    var prio: String?
    var due: String?          // "aaaa-mm-dd"
    var done: Bool
    var doneAt: String?
    var createdAt: String?
    var updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, text, work, steps, prio, due, done
        case doneAt = "done_at", createdAt = "created_at", updatedAt = "updated_at"
    }

    init(text: String, work: Work?, prio: Prio?, due: String?) {
        id = UUID().uuidString.lowercased()
        self.text = text
        self.work = work?.rawValue
        steps = TaskSteps()
        self.prio = prio?.rawValue
        self.due = due
        done = false
        createdAt = ODDate.isoNow()
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id).lowercased()
        text = try c.decode(String.self, forKey: .text)
        work = try c.decodeIfPresent(String.self, forKey: .work)
        steps = (try? c.decodeIfPresent(TaskSteps.self, forKey: .steps)) ?? TaskSteps()
        prio = try c.decodeIfPresent(String.self, forKey: .prio)
        due = try c.decodeIfPresent(String.self, forKey: .due)
        done = (try? c.decodeIfPresent(Bool.self, forKey: .done)) ?? false
        doneAt = try? c.decodeIfPresent(String.self, forKey: .doneAt)
        createdAt = try? c.decodeIfPresent(String.self, forKey: .createdAt)
        updatedAt = try? c.decodeIfPresent(String.self, forKey: .updatedAt)
    }

    var workKind: Work? { work.flatMap(Work.init(rawValue:)) }
    var prioKind: Prio? { prio.flatMap(Prio.init(rawValue:)) }
    var daysToDue: Int? { due.flatMap(ODDate.daysTo) }

    /// Mismo orden que la web: entrega más cercana, luego prioridad, luego la más antigua.
    static func openOrder(_ a: ODTask, _ b: ODTask) -> Bool {
        let da = a.due ?? "9999", db = b.due ?? "9999"
        if da != db { return da < db }
        let pa = a.prioKind?.rank ?? 3, pb = b.prioKind?.rank ?? 3
        if pa != pb { return pa < pb }
        return (a.createdAt ?? "") < (b.createdAt ?? "")
    }

    static func sortedOpen(_ all: [ODTask]) -> [ODTask] {
        all.filter { !$0.done }.sorted(by: openOrder)
    }
}

/// Lo que se envía al guardar (los vacíos se mandan como null para que se borren).
struct TaskPayload: Encodable {
    let task: ODTask
    init(_ t: ODTask) { task = t }
    enum CodingKeys: String, CodingKey { case id, text, work, steps, prio, due, done, done_at }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(task.id, forKey: .id)
        try c.encode(task.text, forKey: .text)
        try c.encode(task.work, forKey: .work)
        try c.encode(task.steps, forKey: .steps)
        try c.encode(task.prio, forKey: .prio)
        try c.encode(task.due, forKey: .due)
        try c.encode(task.done, forKey: .done)
        try c.encode(task.doneAt, forKey: .done_at)
    }
}

// MARK: - Ajustes

struct ODSettings: Codable, Equatable {
    var dim: Double = 0.45
    var bgPath: String?
    var logoPath: String?

    enum CodingKeys: String, CodingKey { case dim, bgPath = "bg_path", logoPath = "logo_path" }

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        dim = (try? c.decodeIfPresent(Double.self, forKey: .dim)) ?? 0.45
        bgPath = try? c.decodeIfPresent(String.self, forKey: .bgPath)
        logoPath = try? c.decodeIfPresent(String.self, forKey: .logoPath)
    }
}

// MARK: - Fechas

enum ODDate {
    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func isoNow() -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.string(from: Date())
    }

    static func string(from date: Date) -> String { dayFormatter.string(from: date) }
    static func date(from s: String) -> Date? { dayFormatter.date(from: String(s.prefix(10))) }

    static func daysTo(_ s: String) -> Int? {
        guard let d = date(from: s) else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: d)).day
    }

    static func pretty(_ s: String, weekday: Bool = true) -> String {
        guard let d = date(from: s) else { return s }
        let f = DateFormatter()
        f.locale = Locale(identifier: "es")
        f.setLocalizedDateFormatFromTemplate(weekday ? "EEE d MMM" : "d MMM")
        return f.string(from: d)
    }

    /// "Entrega hoy", "Entrega mañana", "Atrasada 2 días", "Entrega vie 3 ene"
    static func dueText(_ s: String, done: Bool = false) -> String {
        if done { return "Entrega " + pretty(s, weekday: false) }
        guard let n = daysTo(s) else { return s }
        if n < 0 { return n == -1 ? "Atrasada 1 día" : "Atrasada \(-n) días" }
        if n == 0 { return "Entrega hoy" }
        if n == 1 { return "Entrega mañana" }
        return "Entrega " + pretty(s)
    }

    /// Rojo si está atrasada, amarillo si es hoy o mañana.
    static func dueColor(_ s: String, done: Bool = false) -> Color {
        guard !done, let n = daysTo(s) else { return Theme.dim }
        if n < 0 { return Color(hex: 0xff7a7a) }
        if n <= 1 { return Color(hex: 0xf5c542) }
        return Theme.dim
    }
}

// MARK: - Estilo

enum Theme {
    static let ink = Color(hex: 0xf4f2ee)
    static let dim = Color(hex: 0xf4f2ee).opacity(0.6)
    static let line = Color.white.opacity(0.16)
    static let accent = Color(hex: 0xff5a3c)
    static let glass = Color(red: 12/255, green: 12/255, blue: 14/255).opacity(0.5)
    static let base = Color(hex: 0x111113)

    static let fallbackGradient = RadialGradient(
        colors: [Color(hex: 0x3a3530), Color(hex: 0x1a1817), Color(hex: 0x0d0c0c)],
        center: UnitPoint(x: 0.3, y: 0.1), startRadius: 0, endRadius: 700
    )

    /// Futura viene incluida en iOS (la web usa Jost, que es casi igual).
    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        let name: String
        switch weight {
        case .semibold, .bold, .heavy, .black: name = "Futura-Bold"
        default: name = "Futura-Medium"
        }
        return .custom(name, size: size, relativeTo: style)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255,
                  opacity: opacity)
    }
}
