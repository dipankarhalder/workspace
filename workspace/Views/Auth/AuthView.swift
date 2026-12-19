import SwiftUI
import SwiftData

struct AuthView: View {
    @Environment(\.modelContext) private var modelContext
    let users: [AppUser]
    let onAuthenticated: (AppUser) -> Void

    @State private var fullName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var errorMessage: String?

    private var isFirstUserSetup: Bool {
        users.isEmpty
    }

    var body: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    AppLogoView(size: 64)

                    Text(isFirstUserSetup ? "Super Admin Sign In Setup" : "Sign In")
                        .font(.system(size: 22, weight: .bold, design: .rounded))

                    Text(
                        isFirstUserSetup
                            ? "The user list is empty. Set up the first super_admin account to unlock the workspace."
                            : "Sign in with your internal account credentials."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 14) {
                    if isFirstUserSetup {
                        LabeledInput("Full Name") {
                            TextField("e.g., Alex Rivera", text: $fullName)
                                .appInputFieldStyle()
                        }
                    }

                    LabeledInput("Email") {
                        TextField("name@company.com", text: $email)
                            .appInputFieldStyle()
                    }

                    LabeledInput("Password") {
                        SecureField("Enter password", text: $password)
                            .appInputFieldStyle()
                            .onSubmit(submit)
                    }

                    if isFirstUserSetup {
                        LabeledInput("Confirm Password") {
                            SecureField("Re-enter password", text: $confirmPassword)
                                .appInputFieldStyle()
                                .onSubmit(submit)
                        }
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    Button(action: submit) {
                        Text(isFirstUserSetup ? "Create Super Admin & Continue" : "Sign In")
                    }
                    .buttonStyle(AppPrimaryButtonStyle(fillWidth: true))
                    .padding(.top, 4)
                }
                .padding(22)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(.secondary.opacity(0.18), lineWidth: 1)
                )
            }
            .frame(width: 390)
            .padding(32)
        }
        .frame(minWidth: 880, minHeight: 540)
    }

    private func submit() {
        errorMessage = nil
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        if isFirstUserSetup {
            let cleanName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanName.isEmpty else {
                errorMessage = "Please enter your full name."
                return
            }
            guard !cleanEmail.isEmpty, cleanEmail.contains("@") else {
                errorMessage = "Please enter a valid email address."
                return
            }
            guard password.count >= 4 else {
                errorMessage = "Password must be at least 4 characters."
                return
            }
            guard password == confirmPassword else {
                errorMessage = "Passwords do not match."
                return
            }

            let superAdmin = AppUser(
                fullName: cleanName,
                email: cleanEmail,
                password: password,
                role: .superAdmin
            )
            modelContext.insert(superAdmin)
            onAuthenticated(superAdmin)
        } else {
            guard !cleanEmail.isEmpty, !password.isEmpty else {
                errorMessage = "Please enter both email and password."
                return
            }
            guard let user = users.first(where: { $0.email == cleanEmail }),
                  user.verify(password: password) else {
                errorMessage = "Invalid email or password."
                return
            }
            onAuthenticated(user)
        }
    }
}

private struct LabeledInput<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content
        }
    }
}

#Preview {
    AuthView(users: [], onAuthenticated: { _ in })
        .modelContainer(for: AppUser.self, inMemory: true)
}
