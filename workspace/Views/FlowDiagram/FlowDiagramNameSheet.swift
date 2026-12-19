import SwiftUI

struct FlowDiagramNameSheet: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let confirmLabel: String
    let initialName: String
    let onConfirm: (String) -> Void

    @State private var name: String
    @FocusState private var isFocused: Bool

    init(title: String, confirmLabel: String, initialName: String = "", onConfirm: @escaping (String) -> Void) {
        self.title = title
        self.confirmLabel = confirmLabel
        self.initialName = initialName
        self.onConfirm = onConfirm
        _name = State(initialValue: initialName)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(title)
                    .font(.headline)

                Spacer()

                AppCloseButton {
                    dismiss()
                }
            }

            AppFormField("Diagram Name") {
                TextField("e.g., User Onboarding Flow", text: $name)
                    .appInputFieldStyle()
                    .focused($isFocused)
                    .onSubmit(submit)
            }

            Divider()

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(AppSecondaryButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button(confirmLabel, action: submit)
                    .buttonStyle(AppPrimaryButtonStyle())
                    .disabled(trimmedName.isEmpty)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 380)
        .onAppear {
            isFocused = true
        }
    }

    private func submit() {
        guard !trimmedName.isEmpty else { return }
        onConfirm(trimmedName)
        dismiss()
    }
}
