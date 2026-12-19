import SwiftUI

struct ColumnEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existingColumn: BoardColumn?
    let existingNames: Set<String>
    let onSave: (_ name: String, _ isDoneColumn: Bool) -> Void

    @State private var name: String
    @State private var isDoneColumn: Bool
    @FocusState private var isNameFocused: Bool

    init(
        existingColumn: BoardColumn? = nil,
        existingNames: Set<String>,
        onSave: @escaping (_ name: String, _ isDoneColumn: Bool) -> Void
    ) {
        self.existingColumn = existingColumn
        self.existingNames = existingNames
        self.onSave = onSave

        _name = State(initialValue: existingColumn?.name ?? "")
        _isDoneColumn = State(initialValue: existingColumn?.isDoneColumn ?? false)
    }

    private var formattedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    private var isDuplicate: Bool {
        guard !formattedName.isEmpty else { return false }
        if let existingColumn, existingColumn.name.uppercased() == formattedName {
            return false
        }
        return existingNames.contains(formattedName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(existingColumn == nil ? "Create Column" : "Rename Column")
                    .font(.headline)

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
                Text("Column Name")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("e.g., QA, BLOCKED, BACKLOG", text: $name)
                    .appInputFieldStyle()
                    .focused($isNameFocused)
                    .onSubmit(submit)

                if isDuplicate {
                    Text("A column with this name already exists.")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Toggle("Mark tasks in this column as Done", isOn: $isDoneColumn)
                .toggleStyle(.checkbox)

            Divider()

            HStack {
                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(AppSecondaryButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button(existingColumn == nil ? "Create" : "Save", action: submit)
                    .buttonStyle(AppPrimaryButtonStyle())
                    .disabled(formattedName.isEmpty || isDuplicate)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 360)
        .onAppear {
            isNameFocused = true
        }
    }

    private func submit() {
        guard !formattedName.isEmpty, !isDuplicate else { return }
        onSave(formattedName, isDoneColumn)
        dismiss()
    }
}

#Preview {
    ColumnEditorSheet(existingNames: ["TO DO", "DONE"]) { _, _ in }
}
