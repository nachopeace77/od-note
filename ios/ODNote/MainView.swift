import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var newText = ""
    @State private var newWork: Work?
    @State private var newPrio: Prio?
    @State private var hasDue = false
    @State private var newDue = Date()
    @State private var editing: ODTask?
    @State private var showSettings = false
    @FocusState private var composerFocused: Bool

    var body: some View {
        ZStack {
            BackgroundView(image: model.background, dim: model.settings.dim)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    composer
                    alerts
                    filterRow
                    openList
                    doneList
                    if let m = model.message {
                        Text(m).font(Theme.font(14)).foregroundStyle(Theme.dim)
                    }
                }
                .frame(maxWidth: sizeClass == .regular ? 820 : 640)
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 60)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .refreshable { await model.refresh() }
        }
        .foregroundStyle(Theme.ink)
        .sheet(item: $editing) { task in
            TaskEditorView(task: task)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    // MARK: Encabezado

    private var header: some View {
        HStack(spacing: 14) {
            if let logo = model.logo {
                Image(uiImage: logo)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 140, maxHeight: 52)
                    .accessibilityLabel("Logo")
            }
            Text("Por hacer")
                .font(Theme.font(sizeClass == .regular ? 42 : 34, .semibold, relativeTo: .largeTitle))
            Spacer()
            let all = model.filtered.count
            if all > 0 {
                Text("\(model.filtered.filter(\.done).count)/\(all)")
                    .font(Theme.font(15))
                    .foregroundStyle(Theme.dim)
                    .monospacedDigit()
            }
            Button { showSettings = true } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 18, weight: .medium))
                    .frame(width: 44, height: 44)
                    .glass(22)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Fondo, logo y ajustes")
        }
        .padding(.top, 8)
    }

    // MARK: Nueva nota

    private var composer: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                TextField("", text: $newText, prompt: Text("Nueva nota… ej. Hacer tema de Ismael Tejada").foregroundStyle(Theme.dim))
                    .font(Theme.font(17))
                    .focused($composerFocused)
                    .submitLabel(.done)
                    .onSubmit(addTask)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .glass()
                Button(action: addTask) {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .frame(width: 48, height: 48)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Agregar nota")
            }

            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(text: "Servicio")
                WorkPicker(selection: $newWork)
            }
            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(text: "Prioridad")
                PrioPicker(selection: $newPrio)
            }
            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(text: "Fecha de entrega")
                HStack {
                    Toggle(isOn: $hasDue.animation()) {
                        Text(hasDue ? "Con fecha" : "Sin fecha").font(Theme.font(15))
                    }
                    .toggleStyle(.button)
                    .tint(Theme.ink)
                    if hasDue {
                        DatePicker("Fecha de entrega", selection: $newDue, displayedComponents: .date)
                            .labelsHidden()
                            .environment(\.locale, Locale(identifier: "es"))
                    }
                }
            }
        }
    }

    private func addTask() {
        guard !newText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        model.add(text: newText, work: newWork, prio: newPrio, due: hasDue ? newDue : nil)
        newText = ""
        newWork = nil
        newPrio = nil
        hasDue = false
        newDue = Date()
    }

    // MARK: Avisos

    @ViewBuilder
    private var alerts: some View {
        if !model.alerts.isEmpty {
            VStack(spacing: 8) {
                ForEach(model.alerts) { t in
                    let n = t.daysToDue ?? 0
                    let late = n < 0
                    let lead = late ? "Atrasada: debías entregar" : n == 0 ? "Hoy debes entregar" : "Mañana debes entregar"
                    (Text(lead).font(Theme.font(16, .semibold)) + Text(" " + t.text).font(Theme.font(16)))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        .background((late ? Color(hex: 0xff5c5c, opacity: 0.2) : Color(hex: 0xf5c542, opacity: 0.18)),
                                    in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(late ? Color(hex: 0xff5c5c, opacity: 0.6) : Color(hex: 0xf5c542, opacity: 0.55)))
                }
            }
        }
    }

    // MARK: Filtro

    @ViewBuilder
    private var filterRow: some View {
        let used = model.usedWorks
        if used.count >= 2 {
            FlowLayout {
                Chip(title: "Todas", color: nil, selected: model.filter == nil) { model.filter = nil }
                ForEach(used) { w in
                    Chip(title: w.name, color: w.color, selected: model.filter == w) { model.filter = w }
                }
            }
        }
    }

    // MARK: Listas

    @ViewBuilder
    private var openList: some View {
        let open = model.openTasks
        if open.isEmpty {
            Text("Nada pendiente. Agrega la próxima sesión arriba.")
                .font(Theme.font(17))
                .foregroundStyle(Theme.dim)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 26)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(open) { t in TaskRow(task: t, onEdit: { editing = t }) }
            }
        }
    }

    @ViewBuilder
    private var doneList: some View {
        let done = model.doneTasks
        if !done.isEmpty {
            HStack {
                Text(done.count == 1 ? "1 hecha" : "\(done.count) hechas")
                Spacer()
                Button("Borrar hechas") { model.clearDone() }
                    .underline()
                    .buttonStyle(.plain)
            }
            .font(Theme.font(15))
            .foregroundStyle(Theme.dim)
            .padding(.top, 22)
            LazyVStack(spacing: 0) {
                ForEach(done) { t in TaskRow(task: t, onEdit: { editing = t }) }
            }
        }
    }
}

// MARK: - Fila de una nota

struct TaskRow: View {
    @Environment(AppModel.self) private var model
    let task: ODTask
    let onEdit: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Button { model.toggleDone(task) } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Theme.ink, lineWidth: 2)
                        .background(task.done ? Theme.ink : .clear, in: RoundedRectangle(cornerRadius: 6))
                        .frame(width: 22, height: 22)
                    if task.done {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Color(hex: 0x111111))
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
            .accessibilityLabel((task.done ? "Marcar pendiente: " : "Marcar hecha: ") + task.text)

            VStack(alignment: .leading, spacing: 6) {
                Text(task.text)
                    .font(Theme.font(19, task.done ? .regular : .medium))
                    .strikethrough(task.done)
                    .foregroundStyle(task.done ? Theme.dim : Theme.ink)
                    .shadow(color: .black.opacity(0.5), radius: 3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onEdit)

                Button(action: onEdit) {
                    if let w = task.workKind {
                        Text(w.name)
                            .font(Theme.font(13, .semibold))
                            .foregroundStyle(Color(hex: 0x111111))
                            .padding(.horizontal, 10).frame(minHeight: 28)
                            .background(w.color, in: RoundedRectangle(cornerRadius: 10))
                            .opacity(task.done ? 0.45 : 1)
                    } else {
                        Text("+ Qué hay que hacer")
                            .font(Theme.font(13))
                            .foregroundStyle(Theme.dim)
                            .padding(.horizontal, 10).frame(minHeight: 28)
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                    }
                }
                .buttonStyle(.plain)

                if task.workKind == .completo { steps }

                Button(action: onEdit) { meta }
                    .buttonStyle(.plain)
            }
            .padding(.vertical, 10)

            Button { model.delete(task) } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.dim)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
            .accessibilityLabel("Eliminar: \(task.text)")
        }
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
        .contextMenu {
            Button("Editar", systemImage: "pencil", action: onEdit)
            Button(task.done ? "Marcar pendiente" : "Marcar hecha", systemImage: "checkmark.square") { model.toggleDone(task) }
            Button("Eliminar", systemImage: "trash", role: .destructive) { model.delete(task) }
        }
    }

    private var steps: some View {
        FlowLayout {
            ForEach(Step.allCases) { s in
                let on = task.steps[s]
                Button { model.toggleStep(task, s) } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .strokeBorder(on ? Color(hex: 0x5ee08a) : Theme.ink, lineWidth: 1.5)
                            .background(on ? Color(hex: 0x5ee08a) : .clear, in: Circle())
                            .frame(width: 14, height: 14)
                        Text(s.name).strikethrough(on)
                    }
                    .font(Theme.font(14))
                    .foregroundStyle(on ? Theme.dim : Theme.ink)
                    .padding(.leading, 8).padding(.trailing, 12)
                    .frame(minHeight: 34)
                    .background(Color.black.opacity(0.35), in: Capsule())
                    .overlay(Capsule().strokeBorder(Theme.line))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
            Text("\(task.steps.doneCount)/\(Step.allCases.count)")
                .font(Theme.font(14))
                .foregroundStyle(Theme.dim)
                .monospacedDigit()
                .frame(minHeight: 34)
        }
    }

    @ViewBuilder
    private var meta: some View {
        HStack(spacing: 8) {
            if task.prioKind == nil && task.due == nil {
                Text("+ Prioridad y entrega").font(Theme.font(13)).foregroundStyle(Theme.dim)
            }
            if let p = task.prioKind {
                HStack(spacing: 5) {
                    Circle().fill(p.color).frame(width: 8, height: 8)
                    Text(p.name).font(Theme.font(14, .semibold))
                }
            }
            if let d = task.due {
                Text(ODDate.dueText(d, done: task.done))
                    .font(Theme.font(14, (task.daysToDue ?? 9) <= 1 && !task.done ? .semibold : .regular))
                    .foregroundStyle(ODDate.dueColor(d, done: task.done))
            }
        }
        .frame(minHeight: 30)
    }
}
