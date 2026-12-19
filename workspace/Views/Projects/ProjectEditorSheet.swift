import SwiftUI

struct ProjectEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existingProject: Project?
    let onSave: (_ name: String, _ summary: String, _ theme: ProjectTheme) -> Void
    let onDelete: (() -> Void)?

    @State private var name: String
    @State private var summary: String
    @State private var theme: ProjectTheme
    @FocusState private var isNameFocused: Bool

    init(
        existingProject: Project? = nil,
        onSave: @escaping (_ name: String, _ summary: String, _ theme: ProjectTheme) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.existingProject = existingProject
        self.onSave = onSave
        self.onDelete = onDelete

        _name = State(initialValue: existingProject?.name ?? "")
        _summary = State(initialValue: existingProject?.summary ?? "")
        _theme = State(initialValue: existingProject?.theme ?? .blue)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(existingProject == nil ? "Create Project" : "Edit Project")
                    .font(.title3.bold())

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

            VStack(alignment: .leading, spacing: 6) {
                Text("Project Name")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("e.g., Mobile Web Revamp", text: $name)
                    .appInputFieldStyle()
                    .focused($isNameFocused)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Description")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("Short summary about this project", text: $summary)
                    .appInputFieldStyle()
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Color Theme")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    ForEach(ProjectTheme.allCases) { option in
                        Button {
                            theme = option
                        } label: {
                            Circle()
                                .fill(option.color)
                                .frame(width: 24, height: 24)
                                .overlay {
                                    if theme == option {
                                        Image(systemName: "checkmark")
                                            .font(.caption2.bold())
                                            .foregroundStyle(.white)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .help(option.rawValue)
                    }
                }
            }

            Divider()

            HStack {
                if let onDelete {
                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("Delete Project", systemImage: "trash")
                    }
                    .buttonStyle(AppDestructiveButtonStyle())
                }

                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(AppSecondaryButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button(existingProject == nil ? "Create Project" : "Save") {
                    guard !trimmedName.isEmpty else { return }
                    onSave(
                        trimmedName,
                        summary.trimmingCharacters(in: .whitespacesAndNewlines),
                        theme
                    )
                    dismiss()
                }
                .buttonStyle(AppPrimaryButtonStyle())
                .disabled(trimmedName.isEmpty)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 440)
        .onAppear {
            isNameFocused = true
        }
    }
}

#Preview {
    ProjectEditorSheet { _, _, _ in }
}
