import PhotosUI
import SwiftUI

/// Foto de fondo, logo, oscurecer, avisos, copia de seguridad y salir.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var photoItem: PhotosPickerItem?
    @State private var logoItem: PhotosPickerItem?
    @State private var notifyOn = DueNotifications.enabled
    @State private var notifyTime: Date = {
        let t = DueNotifications.time
        return Calendar.current.date(bySettingHour: t.hour ?? 9, minute: t.minute ?? 0, second: 0, of: Date()) ?? Date()
    }()
    @State private var confirmLogout = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Fondo") {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Cambiar foto", systemImage: "photo")
                    }
                    if model.settings.bgPath != nil {
                        Button("Quitar foto", role: .destructive) { Task { await model.removeImage(.background) } }
                    }
                    VStack(alignment: .leading) {
                        Text("Oscurecer: \(Int(model.settings.dim * 100)) %")
                        Slider(value: Binding(get: { model.settings.dim }, set: { model.setDim($0) }), in: 0...0.85, step: 0.05)
                            .tint(Theme.accent)
                    }
                }

                Section("Logo") {
                    PhotosPicker(selection: $logoItem, matching: .images) {
                        Label("Cambiar logo", systemImage: "seal")
                    }
                    if model.settings.logoPath != nil {
                        Button("Quitar logo", role: .destructive) { Task { await model.removeImage(.logo) } }
                    }
                }

                Section {
                    Toggle("Avisos de entrega", isOn: $notifyOn)
                    if notifyOn {
                        DatePicker("Hora del aviso", selection: $notifyTime, displayedComponents: .hourAndMinute)
                    }
                } header: {
                    Text("Avisos")
                } footer: {
                    Text("Te aviso el día antes («Mañana debes entregar…»), el mismo día («Hoy debes entregar…») y, si queda atrasada, al día siguiente.")
                }

                Section {
                    if let url = model.backupFile() {
                        ShareLink(item: url) { Label("Descargar copia", systemImage: "square.and.arrow.down") }
                    }
                    Link(destination: AppConfig.webURL) { Label("Abrir la versión web", systemImage: "safari") }
                }

                Section {
                    Button("Salir", role: .destructive) { confirmLogout = true }
                }

                if let m = model.message {
                    Section { Text(m).foregroundStyle(.secondary) }
                }
            }
            .font(Theme.font(16))
            .scrollContentBackground(.hidden)
            .background(BackgroundView(image: model.background, dim: max(model.settings.dim, 0.65)))
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Listo") { dismiss() } }
            }
            .overlay {
                if model.busy { ProgressView().controlSize(.large).padding(30).glass(18) }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task { await model.upload(item, as: .background); photoItem = nil }
            }
            .onChange(of: logoItem) { _, item in
                guard let item else { return }
                Task { await model.upload(item, as: .logo); logoItem = nil }
            }
            .onChange(of: notifyOn) { _, on in
                DueNotifications.enabled = on
                Task {
                    if on { _ = await DueNotifications.requestPermission() }
                    await DueNotifications.reschedule(model.allTasks)
                }
            }
            .onChange(of: notifyTime) { _, t in
                DueNotifications.time = Calendar.current.dateComponents([.hour, .minute], from: t)
                Task { await DueNotifications.reschedule(model.allTasks) }
            }
            .confirmationDialog("¿Cerrar sesión en este dispositivo?", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("Salir", role: .destructive) {
                    dismiss()
                    Task { await model.signOut() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
