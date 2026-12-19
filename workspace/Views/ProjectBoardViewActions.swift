import SwiftUI
import SwiftData

enum BoardTaskEditorTarget: Identifiable {
    case create(String)
    case edit(TodoItem)

    var id: String {
        switch self {
        case .create(let statusName): return "create-\(statusName)"
        case .edit(let item): return "edit-\(item.dragIdentifier)"
        }
    }
}

enum BoardColumnEditorTarget: Identifiable {
    case create
    case rename(BoardColumn)

    var id: String {
        switch self {
        case .create: return "create-column"
        case .rename(let col): return "rename-\(col.name)"
        }
    }
}

struct PendingColumnReorder {
    let columnName: String
    let previousOrder: [BoardColumn]
}

extension ProjectBoardView {
    @ViewBuilder
    func taskEditorSheet(for target: BoardTaskEditorTarget) -> some View {
        switch target {
        case .create(let defaultStatusName):
            TaskEditorSheet(
                columns: columns,
                defaultStatusName: defaultStatusName
            ) { title, attributedNotes, statusName, priority, dueDate, isFlagged in
                withAnimation(.snappy(duration: 0.25)) {
                    let newItem = TodoItem(
                        title: title,
                        statusName: statusName,
                        priority: priority,
                        isFlagged: isFlagged,
                        dueDate: dueDate,
                        project: project
                    )
                    newItem.attributedNotes = attributedNotes
                    if let column = columns.first(where: { $0.name == statusName }) {
                        newItem.isDone = column.isDoneColumn
                    }
                    modelContext.insert(newItem)
                }
            }

        case .edit(let item):
            TaskEditorSheet(
                existingItem: item,
                columns: columns
            ) { title, attributedNotes, statusName, priority, dueDate, isFlagged in
                withAnimation(.snappy(duration: 0.25)) {
                    item.title = title
                    item.attributedNotes = attributedNotes
                    item.statusName = statusName
                    if let column = columns.first(where: { $0.name == statusName }) {
                        item.isDone = column.isDoneColumn
                    }
                    item.priority = priority
                    item.dueDate = dueDate
                    item.flagged = isFlagged
                }
            } onDelete: {
                deleteTask(item)
            }
        }
    }

    @ViewBuilder
    func columnEditorSheet(for target: BoardColumnEditorTarget) -> some View {
        let existingNames = Set(columns.map { $0.name.uppercased() })
        switch target {
        case .create:
            ColumnEditorSheet(existingNames: existingNames) { name, isDoneColumn in
                withAnimation(.snappy(duration: 0.25)) {
                    let nextOrder = (columns.map(\.sortOrder).max() ?? -1) + 1
                    modelContext.insert(
                        BoardColumn(
                            name: name,
                            sortOrder: nextOrder,
                            isDoneColumn: isDoneColumn,
                            project: project
                        )
                    )
                }
            }

        case .rename(let column):
            ColumnEditorSheet(existingColumn: column, existingNames: existingNames) { newName, isDoneColumn in
                let oldName = column.name
                withAnimation(.snappy(duration: 0.25)) {
                    column.name = newName
                    column.isDoneColumn = isDoneColumn
                    for item in todos where item.statusName == oldName {
                        item.statusName = newName
                        item.isDone = isDoneColumn
                    }
                }
            }
        }
    }

    func items(for column: BoardColumn) -> [TodoItem] {
        todos.filter { $0.statusName == column.name }
    }

    func moveCard(card: TodoItem?, payload: String?, to targetColumn: BoardColumn) {
        let resolvedCard: TodoItem?
        if let card {
            resolvedCard = card
        } else if let payload, payload.hasPrefix("card:") {
            let idString = String(payload.dropFirst(5))
            resolvedCard = todos.first(where: { $0.dragIdentifier == idString })
        } else {
            resolvedCard = nil
        }

        guard let item = resolvedCard else { return }
        withAnimation(.snappy(duration: 0.25)) {
            item.statusName = targetColumn.name
            item.isDone = targetColumn.isDoneColumn
        }
    }

    func reorderColumn(_ draggedColumn: BoardColumn, to targetColumn: BoardColumn) {
        var ordered = columns
        guard let fromIndex = ordered.firstIndex(of: draggedColumn),
              let toIndex = ordered.firstIndex(of: targetColumn),
              fromIndex != toIndex else { return }

        let moved = ordered.remove(at: fromIndex)
        ordered.insert(moved, at: toIndex)

        withAnimation(.snappy(duration: 0.22)) {
            for (index, column) in ordered.enumerated() {
                column.sortOrder = index
            }
        }
    }

    func finishColumnDrag() {
        defer {
            draggingColumn = nil
            columnOrderBeforeDrag = nil
        }
        guard let dragged = draggingColumn,
              let previousOrder = columnOrderBeforeDrag,
              previousOrder.map(\.dragIdentifier) != columns.map(\.dragIdentifier) else {
            return
        }
        pendingColumnReorder = PendingColumnReorder(columnName: dragged.name, previousOrder: previousOrder)
    }

    func restoreColumnOrder(_ previousOrder: [BoardColumn]) {
        withAnimation(.snappy(duration: 0.22)) {
            for (index, column) in previousOrder.enumerated() {
                column.sortOrder = index
            }
        }
    }

    func deleteTask(_ item: TodoItem) {
        withAnimation(.snappy(duration: 0.25)) {
            if selectedTask == item {
                selectedTask = nil
            }
            modelContext.delete(item)
        }
    }

    func deleteColumn(_ column: BoardColumn) {
        guard let fallback = columns.first(where: { $0 != column }) else { return }
        withAnimation(.snappy(duration: 0.25)) {
            for item in todos where item.statusName == column.name {
                item.statusName = fallback.name
                item.isDone = fallback.isDoneColumn
            }
            modelContext.delete(column)
        }
    }
}
