import SwiftUI

/// Hoja para editar una nota: texto, servicio, pasos, prioridad, entrega y hecha.
struct TaskEditorView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var draft: ODTask
    @State private var work: Work?
    @State private var prio: Prio?
    @State private var hasDue: Bool
    @State private var due: Date
    @State private var confirmDelete = false

    init(task: ODTask) {
        _draft = State(initialValue: task)
        _work = State(initialValue: task.workKind)
        _prio = State(initialValue: task.prioKind)
        _hasDue = State(initialValue: task.due != nil)
        _due = State(initialValue: task.due.flatMap(ODDate.date(from:)) ?? Date())
    }

    var body: some View {
        NavigationStack {
            ZStack {
                BackgroundView(image: model.background, dim: max(model.settings.dim, 0.6))
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionLabel(text: "Nota")
                            TextField("", text: $draft.text, prompt: Text("Escribe la nota").foregroundStyle(Theme.dim), axis: .vertical)
                                .font(Theme.font(19))
                                .lineLimit(1...4)
                                .padding(12)
                                .glass(12)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            SectionLabel(text: "Servicio")
                            WorkPicker(selection: $work)
                        }

                        if work == .completo {
                            VStack(alignment: .leading, spacing: 6) {
                                SectionLabel(text: "Pasos del tema (\(draft.steps.doneCount)/\(Step.allCases.count))")
                                FlowLayout {
                                    ForEach(Step.allCases) { s in
                                        Chip(title: s.name, color: draft.steps[s] ? Color(hex: 0x5ee08a) : nil,
                                             selected: draft.steps[s]) { draft.steps[s].toggle() }
                                    }
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            SectionLabel(text: "Prioridad")
                            PrioPicker(selection: $prio)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            SectionLabel(text: "Fecha de entrega")
                            Toggle(isOn: $hasDue.animation()) {
                                Text("Tiene fecha de entrega").font(Theme.font(16))
                            }
                            .tint(Theme.accent)
                            if hasDue {
                                DatePicker("Fecha de entrega", selection: $due, displayedComponents: .date)
                                    .datePickerStyle(.graphical)
                                    .labelsHidden()
                                    .tint(Theme.accent)
                                    .environment(\.locale, Locale(identifier: "es"))
                                    .padding(8)
                                    .glass(12)
                            }
                        }

                        Toggle(isOn: $draft.done) {
                            Text("Hecha").font(Theme.font(16))
                        }
                        .tint(Color(hex: 0x5ee08a))

                        Button(role: .destructive) { confirmDelete = true } label: {
                            Label("Eliminar nota", systemImage: "trash")
                                .font(Theme.font(16))
                                .foregroundStyle(Color(hex: 0xff7a7a))
                        }
                        .padding(.top, 8)
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(20)
                    .frame(maxWidth: 640)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Editar nota")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo", action: save)
                        .disabled(draft.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .confirmationDialog("¿Eliminar esta nota?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    model.delete(draft)
                    dismiss()
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        var t = draft
        t.text = String(t.text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
        t.work = work?.rawValue
        t.prio = prio?.rawValue
        t.due = hasDue ? ODDate.string(from: due) : nil
        if let original = model.tasks[t.id], original.done != t.done {
            t.doneAt = t.done ? ODDate.isoNow() : nil
            if !t.done { PendingDone.remove(t.id) }
        }
        model.save(t)
        dismiss()
    }
}
