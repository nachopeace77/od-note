import SwiftUI

struct LoginView: View {
    @Environment(AppModel.self) private var model
    @State private var email = ""
    @State private var password = ""
    @State private var signup = false
    @State private var status = ""
    @State private var working = false
    @FocusState private var focus: Field?
    enum Field { case email, password }

    var body: some View {
        ZStack {
            BackgroundView(image: nil, dim: 0.45)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Unity Note").font(Theme.font(44, .semibold))
                    Text("Inicia sesión para ver tu agenda en todos tus dispositivos.")
                        .font(Theme.font(17))
                        .foregroundStyle(Theme.dim)
                        .padding(.bottom, 10)

                    TextField("", text: $email, prompt: Text("Correo").foregroundStyle(Theme.dim))
                        .textContentType(.username)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focus, equals: .email)
                        .submitLabel(.next)
                        .onSubmit { focus = .password }
                        .padding(14).glass()

                    SecureField("", text: $password, prompt: Text("Contraseña").foregroundStyle(Theme.dim))
                        .textContentType(signup ? .newPassword : .password)
                        .focused($focus, equals: .password)
                        .submitLabel(.go)
                        .onSubmit(submit)
                        .padding(14).glass()

                    Button(action: submit) {
                        Group {
                            if working { ProgressView().tint(.white) } else { Text(signup ? "Crear cuenta" : "Entrar") }
                        }
                        .font(Theme.font(17, .semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(working)

                    Text(status)
                        .font(Theme.font(15))
                        .frame(minHeight: 22)

                    Button(signup ? "¿Ya tienes cuenta? Entrar" : "¿No tienes cuenta? Crear cuenta") {
                        signup.toggle()
                        status = ""
                    }
                    .font(Theme.font(15))
                    .underline()
                    .buttonStyle(.plain)
                }
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: 420)
                .padding(.horizontal, 22)
                .padding(.top, 60)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func submit() {
        let e = email.trimmingCharacters(in: .whitespaces)
        guard !e.isEmpty, password.count >= 8 else {
            status = "Escribe tu correo y una contraseña de al menos 8 caracteres."
            return
        }
        working = true
        status = "Un momento…"
        Task {
            let result = signup
                ? await model.signUp(email: e, password: password)
                : await model.signIn(email: e, password: password)
            working = false
            status = result ?? ""
            if result == nil { password = "" }
            if signup, result?.hasPrefix("Listo") == true { signup = false }
        }
    }
}
