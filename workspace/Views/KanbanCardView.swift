import SwiftUI
import SwiftData

struct KanbanCardView: View {
    @Bindable var todo: TodoItem
    let columns: [BoardColumn]
    let isSelected: Bool
    let isBeingDragged: Bool
    let onDragStart: () -> Void
    let onSelect: () -> Void

    @State private var isHovered = false
    @Environment(\.colorScheme) private var colorScheme

    private var cardBackground: Color {
        if todo.flagged {
            return colorScheme == .dark
                ? Color(red: 0.33, green: 0.28, blue: 0.12)
                : Color(red: 1.0, green: 0.96, blue: 0.82)
        }
        return Color(nsColor: .textBackgroundColor)
    }

    var body: some View {
        cardContent
            .opacity(isBeingDragged ? 0.35 : 1.0)
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.12)) {
                    isHovered = hovering
                }
            }
            .onTapGesture(perform: onSelect)
            .onDrag {
                onDragStart()
                return NSItemProvider(object: "card:\(todo.dragIdentifier)" as NSString)
            } preview: {
                cardPreview
            }
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(todo.title)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)

            if !todo.taskNotes.isEmpty {
                Text(todo.taskNotes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            HStack(spacing: 10) {
                Label("Created: \(formattedDate(todo.createdAt))", systemImage: "clock")
                    .foregroundStyle(.secondary)

                if let dueDate = todo.dueDate {
                    Label("End: \(formattedDate(dueDate))", systemImage: "calendar")
                        .foregroundStyle(isOverdue(dueDate) ? .red : .secondary)
                }
            }
            .font(.system(size: 10))
            .lineLimit(1)

            HStack(spacing: 6) {
                Text(todo.priority.label)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(todo.priority.color)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(todo.priority.color.opacity(0.12), in: Capsule())

                if todo.flagged {
                    Image(systemName: "flag")
                        .font(.system(size: 10))
                        .foregroundStyle(.red)
                }

                Spacer(minLength: 4)

                Menu {
                    Menu("Move to") {
                        ForEach(columns) { column in
                            Button {
                                withAnimation(.snappy(duration: 0.25)) {
                                    todo.statusName = column.name
                                    todo.isDone = column.isDoneColumn
                                }
                            } label: {
                                if todo.statusName == column.name {
                                    Label(column.name, systemImage: "checkmark")
                                } else {
                                    Text(column.name)
                                }
                            }
                        }
                    }

                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            todo.flagged.toggle()
                        }
                    } label: {
                        Label(todo.flagged ? "Remove Flag" : "Flag Task", systemImage: "flag")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(isHovered ? Color.orange : Color.secondary.opacity(0.8))
                        .frame(width: 18, height: 18)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
            .padding(.top, 2)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground, in: RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(
                    isSelected
                        ? Color.accentColor
                        : (isHovered ? Color.accentColor.opacity(0.45) : Color.secondary.opacity(0.18)),
                    lineWidth: isSelected ? 1.6 : (isHovered ? 1.2 : 0.8)
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 6))
    }

    private func formattedDate(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).year(.twoDigits))
    }

    private func isOverdue(_ dueDate: Date) -> Bool {
        guard !todo.isDone else { return false }
        let startOfToday = Calendar.current.startOfDay(for: .now)
        let startOfDue = Calendar.current.startOfDay(for: dueDate)
        return startOfDue < startOfToday
    }

    private var cardPreview: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(todo.title)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(2)
            Text(todo.priority.label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(todo.priority.color)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(todo.priority.color.opacity(0.14), in: Capsule())
        }
        .padding(11)
        .frame(width: 245, alignment: .leading)
        .background(cardBackground, in: RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(Color.accentColor.opacity(0.5), lineWidth: 1.2)
        )
    }
}

#Preview {
    VStack {
        KanbanCardView(
            todo: TodoItem(
                title: "Fast trip search",
                notes: "Reduce search response latency",
                statusName: "IN PROGRESS",
                priority: .high,
                isFlagged: true
            ),
            columns: [BoardColumn(name: "TO DO", sortOrder: 0)],
            isSelected: false,
            isBeingDragged: false,
            onDragStart: {},
            onSelect: {}
        )
    }
    .padding()
    .frame(width: 260)
    .modelContainer(for: [TodoItem.self, BoardColumn.self], inMemory: true)
}
