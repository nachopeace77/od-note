import AppIntents
import SwiftUI
import UIKit
import WidgetKit

@main
struct ODNoteWidgetBundle: WidgetBundle {
    var body: some Widget {
        ODNoteWidget()
    }
}

struct ODNoteWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppConfig.widgetKind, provider: Provider()) { entry in
            ODNoteWidgetView(entry: entry)
        }
        .configurationDisplayName("Unity Note")
        .description("Tus pendientes. Toca el cuadrito para marcar una nota como hecha.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// MARK: - Datos

struct ODEntry: TimelineEntry {
    let date: Date
    let signedIn: Bool
    let tasks: [ODTask]      // pendientes, ya ordenadas
    let dim: Double
    let background: UIImage?
    let logo: UIImage?

    static let sample = ODEntry(
        date: .now, signedIn: true,
        tasks: [
            ODTask(text: "Mezcla de Ismael Tejada", work: .mezcla, prio: .alta, due: ODDate.string(from: .now)),
            ODTask(text: "Beat para Luna", work: .beat, prio: .media, due: ODDate.string(from: .now.addingTimeInterval(86400))),
            ODTask(text: "Tema completo — Rafa", work: .completo, prio: nil, due: nil),
        ],
        dim: 0.45, background: nil, logo: nil)
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ODEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (ODEntry) -> Void) {
        if context.isPreview {
            completion(.sample)
            return
        }
        completion(Self.makeEntry(size: context.displaySize))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ODEntry>) -> Void) {
        Task {
            await Self.refreshFromServer()
            let entry = Self.makeEntry(size: context.displaySize)
            // Vuelve a consultar en ~15 min (iOS decide el momento exacto) o a medianoche,
            // para que "hoy / mañana" cambien solos.
            let now = Date()
            let in15 = now.addingTimeInterval(15 * 60)
            let midnight = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 1), matchingPolicy: .nextTime) ?? in15
            completion(Timeline(entries: [entry], policy: .after(min(in15, midnight))))
        }
    }

    /// Descarga tareas y ajustes nuevos (incluye lo que agregaste desde la web).
    static func refreshFromServer() async {
        guard supabase.auth.currentSession != nil else { return }
        await PendingDone.flush()
        if let tasks = try? await API.fetchTasks() {
            SharedCache.saveTasks(PendingDone.apply(to: tasks))
        }
        if let s = try? await API.fetchSettings() {
            SharedCache.saveSettings(s)
            await SharedCache.syncImages(for: s)
        }
    }

    static func makeEntry(size: CGSize) -> ODEntry {
        let signedIn = supabase.auth.currentSession != nil
        let tasks = ODTask.sortedOpen(PendingDone.apply(to: SharedCache.loadTasks()))
        let s = SharedCache.loadSettings()
        // Fondo recortado al tamaño exacto del widget (las imágenes grandes no se muestran en widgets).
        var bg: UIImage?
        if let img = SharedCache.backgroundImage() {
            let scale: CGFloat = 3
            var px = CGSize(width: size.width * scale, height: size.height * scale)
            let maxArea: CGFloat = 1_400_000
            if px.width * px.height > maxArea {
                let k = (maxArea / (px.width * px.height)).squareRoot()
                px = CGSize(width: px.width * k, height: px.height * k)
            }
            bg = img.filling(CGSize(width: px.width.rounded(), height: px.height.rounded()))
        }
        return ODEntry(date: .now, signedIn: signedIn, tasks: signedIn ? tasks : [],
                       dim: s.dim, background: bg, logo: SharedCache.logoImage())
    }
}

// MARK: - Vista

struct ODNoteWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ODEntry

    private var maxRows: Int { family == .systemLarge ? 7 : 3 }

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemLarge ? 8 : 5) {
            header
            if !entry.signedIn {
                Spacer(minLength: 0)
                Text("Abre Unity Note e inicia sesión.")
                    .font(Theme.font(15))
                    .foregroundStyle(Theme.dim)
                Spacer(minLength: 0)
            } else if entry.tasks.isEmpty {
                Spacer(minLength: 0)
                Text("Nada pendiente.")
                    .font(Theme.font(15))
                    .foregroundStyle(Theme.dim)
                Spacer(minLength: 0)
            } else {
                ForEach(entry.tasks.prefix(maxRows)) { task in
                    row(task)
                }
                Spacer(minLength: 0)
                if entry.tasks.count > maxRows {
                    Text("+\(entry.tasks.count - maxRows) más")
                        .font(Theme.font(12))
                        .foregroundStyle(Theme.dim)
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) { background }
        .widgetURL(URL(string: "odnote://abrir"))
    }

    private var header: some View {
        HStack(spacing: 8) {
            if let logo = entry.logo {
                Image(uiImage: logo)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 90, maxHeight: family == .systemLarge ? 30 : 22, alignment: .leading)
            }
            Text("Por hacer")
                .font(Theme.font(family == .systemLarge ? 20 : 16, .semibold))
                .shadow(color: .black.opacity(0.5), radius: 3)
            Spacer(minLength: 0)
            if entry.signedIn {
                Text("\(entry.tasks.count)")
                    .font(Theme.font(13))
                    .foregroundStyle(Theme.dim)
                    .monospacedDigit()
            }
        }
    }

    private func row(_ task: ODTask) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Button(intent: ToggleTaskIntent(taskID: task.id)) {
                RoundedRectangle(cornerRadius: 5)
                    .strokeBorder(Theme.ink, lineWidth: 2)
                    .frame(width: 20, height: 20)
                    .contentShape(Rectangle())
                    .padding(.top, 1)
            }
            .buttonStyle(.plain)
            .invalidatableContent()
            .accessibilityLabel("Marcar hecha: \(task.text)")

            VStack(alignment: .leading, spacing: 1) {
                Text(task.text)
                    .font(Theme.font(family == .systemLarge ? 15 : 14, .medium))
                    .lineLimit(1)
                    .shadow(color: .black.opacity(0.5), radius: 3)
                meta(task)
            }
        }
    }

    @ViewBuilder
    private func meta(_ task: ODTask) -> some View {
        HStack(spacing: 6) {
            if let w = task.workKind {
                HStack(spacing: 3) {
                    Circle().fill(w.color).frame(width: 7, height: 7)
                    Text(w.name).foregroundStyle(w.color)
                }
            }
            if let p = task.prioKind {
                Text(p.name).foregroundStyle(p.color)
            }
            if let due = task.due {
                Text(ODDate.dueText(due)).foregroundStyle(ODDate.dueColor(due))
            }
        }
        .font(Theme.font(11, .semibold))
        .lineLimit(1)
    }

    private var background: some View {
        ZStack {
            if let bg = entry.background {
                Image(uiImage: bg).resizable().scaledToFill()
            } else {
                Theme.fallbackGradient
            }
            Color.black.opacity(entry.dim)
        }
    }
}

#Preview(as: .systemMedium) {
    ODNoteWidget()
} timeline: {
    ODEntry.sample
}
