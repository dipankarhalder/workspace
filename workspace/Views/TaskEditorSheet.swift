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
    @StateObject private var richTextController = RichTextController()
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
                Text("Title")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("e.g., Optimize experience for mobile web", text: $title)
                    .appInputFieldStyle()
                    .focused($isTitleFocused)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Description")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                VStack(spacing: 0) {
                    RichTextToolbar(controller: richTextController)
                    Divider()
                    RichTextEditorView(
                        attributedText: $attributedNotes,
                        controller: richTextController
                    )
                    .frame(minHeight: 220, maxHeight: .infinity)
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.secondary.opacity(0.28), lineWidth: 1)
                )
            }

            HStack(alignment: .bottom, spacing: 20) {
                LabeledPicker("Status") {
                    AppSelectMenu(
                        selection: $statusName,
                        options: columns.map(\.name),
                        fillWidth: false
                    ) { name in
                        Text(name)
                    }
                    .fixedSize()
                }

                LabeledPicker("Priority") {
                    AppSelectMenu(
                        selection: $priority,
                        options: TaskPriority.allCases,
                        fillWidth: false
                    ) { item in
                        Text(item.label)
                    }
                    .fixedSize()
                }

                LabeledPicker("End Date") {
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

private struct LabeledPicker<Content: View>: View {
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
    TaskEditorSheet(
        columns: [
            BoardColumn(name: "TO DO", sortOrder: 0),
            BoardColumn(name: "DONE", sortOrder: 1, isDoneColumn: true)
        ],
        onSave: { _, _, _, _, _, _ in }
    )
}
