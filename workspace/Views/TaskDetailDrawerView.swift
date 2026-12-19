import SwiftUI
import SwiftData

struct TaskDetailDrawerView: View {
    @Bindable var todo: TodoItem
    let columns: [BoardColumn]
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onClose: () -> Void

    private var isOverdue: Bool {
        guard let dueDate = todo.dueDate, !todo.isDone else { return false }
        let startOfToday = Calendar.current.startOfDay(for: .now)
        let startOfDue = Calendar.current.startOfDay(for: dueDate)
        return startOfDue < startOfToday
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header bar
            HStack(spacing: 10) {
                Text("Task Details")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                if todo.flagged {
                    Label("Flagged", systemImage: "flag")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(.red.opacity(0.12), in: Capsule())
                }

                Spacer()

                Button(action: onEdit) {
                    Label("Edit", systemImage: "square.and.pencil")
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight, horizontalPadding: 12))

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(AppDestructiveButtonStyle(height: AppControlMetrics.headerHeight, horizontalPadding: 12))
                .help("Delete Task")

                Button(action: onClose) {
                    Image(systemName: "xmark.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .help("Close")
            }

            Divider()

            // Title
            Text(todo.title)
                .font(.title2.bold())
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)

            // Quick Properties Grid
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
                GridRow {
                    Text("Status")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    AppSelectMenu(
                        selection: Binding(
                            get: { todo.statusName },
                            set: { newStatus in
                                withAnimation(.snappy(duration: 0.25)) {
                                    todo.statusName = newStatus
                                    if let col = columns.first(where: { $0.name == newStatus }) {
                                        todo.isDone = col.isDoneColumn
                                    }
                                }
                            }
                        ),
                        options: columns.map(\.name),
                        fillWidth: false
                    ) { name in
                        Text(name)
                    }
                    .fixedSize()
                }

                GridRow {
                    Text("Priority")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    AppSelectMenu(
                        selection: Binding(
                            get: { todo.priority },
                            set: { todo.priority = $0 }
                        ),
                        options: TaskPriority.allCases,
                        fillWidth: false
                    ) { item in
                        Text(item.label)
                    }
                    .fixedSize()
                }

                GridRow {
                    Text("Created")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Label(
                        todo.createdAt.formatted(date: .abbreviated, time: .shortened),
                        systemImage: "clock"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                }

                GridRow {
                    Text("End Date")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    if let dueDate = todo.dueDate {
                        Label(
                            dueDate.formatted(date: .abbreviated, time: .omitted),
                            systemImage: "calendar"
                        )
                        .font(.subheadline)
                        .foregroundStyle(isOverdue ? .red : .primary)
                    } else {
                        Text("Not set")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    }
                }

                GridRow {
                    Text("Flagged")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Toggle("Highlight card yellow", isOn: Binding(
                        get: { todo.flagged },
                        set: { newValue in
                            withAnimation(.snappy(duration: 0.2)) {
                                todo.flagged = newValue
                            }
                        }
                    ))
                    .toggleStyle(.checkbox)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(.secondary.opacity(0.15), lineWidth: 1)
            )

            // Description Section
            VStack(alignment: .leading, spacing: 6) {
                Text("Description")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                let attrNotes = todo.attributedNotes
                let hasAttachment = attrNotes.length > 0 && attrNotes.containsAttachments(in: NSRange(location: 0, length: attrNotes.length))
                let isEmptyDescription = todo.taskNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !hasAttachment

                if isEmptyDescription {
                    Text("No description provided.")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(12)
                        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(.secondary.opacity(0.2), lineWidth: 1)
                        )
                } else {
                    RichTextDisplayView(attributedText: attrNotes)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(.secondary.opacity(0.2), lineWidth: 1)
                        )
                }
            }
        }
        .padding(20)
        .frame(width: 440)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color(nsColor: .separatorColor))
                .frame(width: 1)
        }
    }
}

#Preview {
    TaskDetailDrawerView(
        todo: TodoItem(
            title: "Optimize experience for mobile web",
            notes: "Review checkout flow and responsive layout breakpoints.",
            statusName: "IN PROGRESS",
            priority: .high,
            isFlagged: true,
            dueDate: .now
        ),
        columns: [
            BoardColumn(name: "TO DO", sortOrder: 0),
            BoardColumn(name: "IN PROGRESS", sortOrder: 1),
            BoardColumn(name: "DONE", sortOrder: 2, isDoneColumn: true)
        ],
        onEdit: {},
        onDelete: {},
        onClose: {}
    )
    .frame(height: 620)
    .modelContainer(for: [TodoItem.self, BoardColumn.self], inMemory: true)
}
