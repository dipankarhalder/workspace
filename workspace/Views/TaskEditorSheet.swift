import AppKit
import SwiftUI

struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existingItem: TodoItem?
    let columns: [BoardColumn]
    let defaultStatusName: String
    let onSave: (
        _ title: String,
        _ attributedNotes: NSAttributedString,
        _ statusName: String,
        _ priority: TaskPriority,
        _ dueDate: Date?,
        _ isFlagged: Bool
    ) -> Void
    let onDelete: (() -> Void)?

    @State private var title: String
    @State private var attributedNotes: NSAttributedString
    @State private var statusName: String
    @State private var priority: TaskPriority
    @State private var hasEndDate: Bool
    @State private var dueDate: Date
    @State private var isFlagged: Bool
    @FocusState private var isTitleFocused: Bool

    init(
        existingItem: TodoItem? = nil,
        columns: [BoardColumn],
        defaultStatusName: String = "TO DO",
        onSave: @escaping (
            _ title: String,
            _ attributedNotes: NSAttributedString,
            _ statusName: String,
            _ priority: TaskPriority,
            _ dueDate: Date?,
            _ isFlagged: Bool
        ) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.existingItem = existingItem
        self.columns = columns
        self.defaultStatusName = defaultStatusName
        self.onSave = onSave
        self.onDelete = onDelete

        let initialStatus = existingItem?.statusName ?? defaultStatusName
        let resolvedStatus = columns.contains(where: { $0.name == initialStatus })
            ? initialStatus
            : (columns.first?.name ?? initialStatus)

        _title = State(initialValue: existingItem?.title ?? "")
        _attributedNotes = State(initialValue: existingItem?.attributedNotes ?? NSAttributedString())
        _statusName = State(initialValue: resolvedStatus)
        _priority = State(initialValue: existingItem?.priority ?? .medium)
        if let existingItem {
            _hasEndDate = State(initialValue: existingItem.dueDate != nil)
            _dueDate = State(initialValue: existingItem.dueDate ?? .now)
        } else {
            _hasEndDate = State(initialValue: true)
            _dueDate = State(initialValue: Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now)
        }
        _isFlagged = State(initialValue: existingItem?.flagged ?? false)
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(existingItem == nil ? "Create Task" : "Edit Task")
                    .font(.title3.bold())

                Spacer()

                AppCloseButton {
                    dismiss()
                }
            }

            AppFormField("Title", spacing: 6) {
                TextField("e.g., Optimize experience for mobile web", text: $title)
                    .appInputFieldStyle()
                    .focused($isTitleFocused)
            }

            AppFormField("Description", spacing: 6) {
                AppRichTextEditorBox(attributedText: $attributedNotes, minHeight: 220)
            }

            HStack(alignment: .bottom, spacing: 20) {
                AppFormField("Status", spacing: 4) {
                    AppSelectMenu(
                        selection: $statusName,
                        options: columns.map(\.name),
                        fillWidth: false
                    ) { name in
                        Text(name)
                    }
                    .fixedSize()
                }

                AppFormField("Priority", spacing: 4) {
                    AppSelectMenu(
                        selection: $priority,
                        options: TaskPriority.allCases,
                        fillWidth: false
                    ) { item in
                        Text(item.label)
                    }
                    .fixedSize()
                }

                AppFormField("End Date", spacing: 4) {
                    HStack(spacing: 10) {
                        Toggle("Set date", isOn: $hasEndDate.animation(.snappy(duration: 0.18)))
                            .toggleStyle(.checkbox)
                            .font(.subheadline)
                            .frame(height: AppControlMetrics.controlHeight)

                        if hasEndDate {
                            DatePicker("", selection: $dueDate, displayedComponents: .date)
                                .labelsHidden()
                                .datePickerStyle(.compact)
                                .appDateBoxStyle()
                                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .leading)))
                        }
                    }
                }

                Spacer()

                Toggle(isOn: $isFlagged) {
                    Label("Flagged (highlight yellow)", systemImage: "flag")
                        .foregroundStyle(isFlagged ? .red : .primary)
                }
                .toggleStyle(.checkbox)
                .font(.subheadline)
                .frame(height: AppControlMetrics.controlHeight)
            }

            Divider()

            HStack {
                if let onDelete {
                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    .buttonStyle(AppDestructiveButtonStyle())
                }

                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(AppSecondaryButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button(existingItem == nil ? "Create" : "Save") {
                    guard !trimmedTitle.isEmpty else { return }
                    onSave(
                        trimmedTitle,
                        attributedNotes,
                        statusName,
                        priority,
                        hasEndDate ? dueDate : nil,
                        isFlagged
                    )
                    dismiss()
                }
                .buttonStyle(AppPrimaryButtonStyle())
                .disabled(trimmedTitle.isEmpty)
                .keyboardShortcut(.return, modifiers: .command)
            }
        }
        .padding(24)
        .frame(width: 780, height: 630)
        .onAppear {
            isTitleFocused = true
        }
    }
}

#Preview {
    TaskEditorSheet(
        columns: [
            BoardColumn(name: "TO DO", sortOrder: 0),
            BoardColumn(name: "DONE", sortOrder: 1, isDoneColumn: true)
        ],
        onSave: { _, _, _, _, _, _ in }
    )
}
