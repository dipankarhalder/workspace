import SwiftUI
import SwiftData

struct TeamManagementSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let users: [AppUser]
    let currentUser: AppUser

    @State private var fullName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var role: UserRole = .member
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Team & User Accounts")
                        .font(.headline)
                    Text("Only Super Admin can add internal users.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            List {
                ForEach(users) { user in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(user.fullName)
                                    .font(.subheadline.weight(.semibold))
                                if user.email == currentUser.email {
                                    Text("(You)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Text(user.email)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text(user.role.rawValue)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                (user.role == .superAdmin ? Color.indigo : Color.blue).opacity(0.14),
                                in: Capsule()
                            )
                            .foregroundStyle(user.role == .superAdmin ? Color.indigo : Color.blue)

                        if currentUser.role == .superAdmin && user.email != currentUser.email {
                            Button(role: .destructive) {
                                modelContext.delete(user)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .frame(height: 180)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(.secondary.opacity(0.2), lineWidth: 1)
            )

            if currentUser.role == .superAdmin {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Add Team User")
                        .font(.subheadline.weight(.semibold))

                    HStack(spacing: 10) {
                        TextField("Full Name", text: $fullName)
                            .appInputFieldStyle()
                        TextField("Email", text: $email)
                            .appInputFieldStyle()
                    }

                    HStack(spacing: 10) {
                        SecureField("Password (min 4 chars)", text: $password)
                            .appInputFieldStyle()

                        AppSelectMenu(selection: $role, options: UserRole.allCases, fillWidth: false) { r in
                            Text(r.displayName)
                        }
                        .fixedSize()

                        Button("Add User", action: addUser)
                            .buttonStyle(AppPrimaryButtonStyle())
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                .padding(12)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
            }

            HStack {
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(AppSecondaryButtonStyle())
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(width: 560)
    }

    private func addUser() {
        errorMessage = nil
        let cleanName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard !cleanName.isEmpty else {
            errorMessage = "Full name is required."
            return
        }
        guard !cleanEmail.isEmpty, cleanEmail.contains("@") else {
            errorMessage = "Enter a valid email address."
            return
        }
        guard !users.contains(where: { $0.email == cleanEmail }) else {
            errorMessage = "A user with this email already exists."
            return
        }
        guard password.count >= 4 else {
            errorMessage = "Password must be at least 4 characters."
            return
        }

        modelContext.insert(
            AppUser(
                fullName: cleanName,
                email: cleanEmail,
                password: password,
                role: role
            )
        )
        fullName = ""
        email = ""
        password = ""
        role = .member
    }
}
