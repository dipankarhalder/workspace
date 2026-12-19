import AppKit
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ProjectBoardView: View {
    @Environment(\.modelContext) var modelContext
    @Query(sort: \BoardColumn.sortOrder) private var allColumns: [BoardColumn]
    @Query(sort: \TodoItem.createdAt, order: .reverse) private var allTodos: [TodoItem]

    let project: Project
    let onBack: () -> Void

    @State var editorTarget: BoardTaskEditorTarget?
    @State var columnEditorTarget: BoardColumnEditorTarget?
    @State var selectedTask: TodoItem?
    @State var draggingCard: TodoItem?
    @State var draggingColumn: BoardColumn?
    @State var columnOrderBeforeDrag: [BoardColumn]?
    @State var pendingColumnReorder: PendingColumnReorder?

    var columns: [BoardColumn] {
        allColumns.filter { $0.project == project }
    }

    var todos: [TodoItem] {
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
                    completedCount: project.completedTaskCount,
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
                                onFinishColumnDrag: finishColumnDrag,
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
            taskEditorSheet(for: target)
        }
        .sheet(item: $columnEditorTarget) { target in
            columnEditorSheet(for: target)
        }
    }
}
