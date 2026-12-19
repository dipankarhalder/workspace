import AppKit
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

private enum EditorTarget: Identifiable {
    case create(String)
    case edit(TodoItem)

    var id: String {
        switch self {
        case .create(let statusName): return "create-\(statusName)"
        case .edit(let item): return "edit-\(item.dragIdentifier)"
        }
    }
}

private enum ColumnEditorTarget: Identifiable {
    case create
    case rename(BoardColumn)

    var id: String {
        switch self {
        case .create: return "create-column"
        case .rename(let col): return "rename-\(col.name)"
        }
    }
}

private struct PendingColumnReorder {
    let columnName: String
    let previousOrder: [BoardColumn]
}

struct ProjectBoardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BoardColumn.sortOrder) private var allColumns: [BoardColumn]
    @Query(sort: \TodoItem.createdAt, order: .reverse) private var allTodos: [TodoItem]

    let project: Project
    let onBack: () -> Void

    @State private var editorTarget: EditorTarget?
    @State private var columnEditorTarget: ColumnEditorTarget?
    @State private var selectedTask: TodoItem?
    @State private var draggingCard: TodoItem?
    @State private var draggingColumn: BoardColumn?
    @State private var columnOrderBeforeDrag: [BoardColumn]?
    @State private var pendingColumnReorder: PendingColumnReorder?

    private var columns: [BoardColumn] {
        allColumns.filter { $0.project == project }
    }

    private var todos: [TodoItem] {
        allTodos.filter { $0.project == project }
    }

    private var isShowingColumnReorderAlert: Binding<Bool> {
        Binding(
            get: { pendingColumnReorder != nil },
            set: { isPresented in
                if !isPresented {
                    pendingColumnReorder = nil
                }
            }
        )
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            VStack(spacing: 0) {
                BoardHeaderView(
                    projectName: project.name,
                    completedCount: completedCount,
                    totalCount: todos.count,
                    onBack: onBack
                ) {
                    editorTarget = .create(columns.first?.name ?? "TO DO")
                }

                ScrollView(.horizontal, showsIndicators: true) {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(columns) { column in
                            KanbanColumnView(
                                column: column,
                                allColumns: columns,
                                items: items(for: column),
                                canDeleteColumn: columns.count > 1,
                                selectedTask: selectedTask,
                                draggingCard: $draggingCard,
                                draggingColumn: $draggingColumn,
                                onQuickAdd: {
                                    editorTarget = .create(column.name)
                                },
                                onSelect: { item in
                                    withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
                                        selectedTask = (selectedTask == item) ? nil : item
                                    }
                                },
                                onRenameColumn: {
                                    columnEditorTarget = .rename(column)
                                },
                                onDeleteColumn: {
                                    deleteColumn(column)
                                },
                                onColumnDragStart: {
                                    draggingCard = nil
                                    draggingColumn = column
                                    columnOrderBeforeDrag = columns
                                },
                                onFinishColumnDrag: {
                                    finishColumnDrag()
                                },
                                onMoveCard: { card, payload, targetColumn in
                                    moveCard(card: card, payload: payload, to: targetColumn)
                                },
                                onReorderColumn: { draggedColumn, targetColumn in
                                    reorderColumn(draggedColumn, to: targetColumn)
                                }
                            )
                        }

                        Button {
                            columnEditorTarget = .create
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(.secondary)
                                .frame(width: 40, height: 40)
                                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(.secondary.opacity(0.18), lineWidth: 0.8)
                                )
                        }
                        .buttonStyle(.plain)
                        .help("Create new column")
                    }
                    .padding(16)
                    .animation(.snappy(duration: 0.22), value: columns.map(\.dragIdentifier))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(nsColor: .windowBackgroundColor))
                .onContinuousHover { _ in
                    if NSEvent.pressedMouseButtons == 0,
                       draggingCard != nil || draggingColumn != nil {
                        if let previousOrder = columnOrderBeforeDrag,
                           pendingColumnReorder == nil {
                            restoreColumnOrder(previousOrder)
                        }
                        draggingCard = nil
                        draggingColumn = nil
                        columnOrderBeforeDrag = nil
                    }
                }
            }
            .zIndex(0)

            if let selectedTask {
                Color.black.opacity(0.16)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(duration: 0.28, bounce: 0.1)) {
                            self.selectedTask = nil
                        }
                    }
                    .transition(.opacity)
                    .zIndex(1)

                TaskDetailDrawerView(
                    todo: selectedTask,
                    columns: columns,
                    onEdit: {
                        editorTarget = .edit(selectedTask)
                    },
                    onDelete: {
                        deleteTask(selectedTask)
                    },
                    onClose: {
                        withAnimation(.spring(duration: 0.28, bounce: 0.1)) {
                            self.selectedTask = nil
                        }
                    }
                )
                .transition(.move(edge: .trailing))
                .zIndex(2)
            }
        }
        .onAppear {
            SampleBoardSeeder.seedDefaultColumnsIfNeeded(for: project, in: modelContext)
        }
        .alert(
            "Confirm Column Move",
            isPresented: isShowingColumnReorderAlert,
            presenting: pendingColumnReorder
        ) { pending in
            Button("Moved by Mistake (Undo)", role: .cancel) {
                restoreColumnOrder(pending.previousOrder)
                pendingColumnReorder = nil
            }
            Button("Yes, Keep Here") {
                pendingColumnReorder = nil
            }
        } message: { pending in
            Text("Did you mean to move the \"\(pending.columnName)\" column to this position, or was it moved by mistake?")
        }
        .sheet(item: $editorTarget) { target in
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
        .sheet(item: $columnEditorTarget) { target in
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
    }

    private var doneColumnNames: Set<String> {
        Set(columns.filter(\.isDoneColumn).map(\.name))
    }

    private var completedCount: Int {
        todos.filter { doneColumnNames.contains($0.statusName) || $0.isDone }.count
    }

    private func items(for column: BoardColumn) -> [TodoItem] {
        todos.filter { $0.statusName == column.name }
    }

    private func moveCard(card: TodoItem?, payload: String?, to targetColumn: BoardColumn) {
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

    private func reorderColumn(_ draggedColumn: BoardColumn, to targetColumn: BoardColumn) {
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

    private func finishColumnDrag() {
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

    private func restoreColumnOrder(_ previousOrder: [BoardColumn]) {
        withAnimation(.snappy(duration: 0.22)) {
            for (index, column) in previousOrder.enumerated() {
                column.sortOrder = index
            }
        }
    }

    private func deleteTask(_ item: TodoItem) {
        withAnimation(.snappy(duration: 0.25)) {
            if selectedTask == item {
                selectedTask = nil
            }
            modelContext.delete(item)
        }
    }

    private func deleteColumn(_ column: BoardColumn) {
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
