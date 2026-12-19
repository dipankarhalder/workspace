import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct KanbanColumnView: View {
    let column: BoardColumn
    let allColumns: [BoardColumn]
    let items: [TodoItem]
    let canDeleteColumn: Bool
    let selectedTask: TodoItem?
    @Binding var draggingCard: TodoItem?
    @Binding var draggingColumn: BoardColumn?
    let onQuickAdd: () -> Void
    let onSelect: (TodoItem) -> Void
    let onRenameColumn: () -> Void
    let onDeleteColumn: () -> Void
    let onColumnDragStart: () -> Void
    let onFinishColumnDrag: () -> Void
    let onMoveCard: (TodoItem?, String?, BoardColumn) -> Void
    let onReorderColumn: (BoardColumn, BoardColumn) -> Void

    @State private var isCardDropTargeted = false
    @Environment(\.colorScheme) private var colorScheme

    private var isDraggingThisColumn: Bool {
        draggingColumn == column
    }

    private var columnBackground: Color {
        if isCardDropTargeted {
            return Color.accentColor.opacity(0.08)
        }
        if colorScheme == .dark {
            return Color(nsColor: .controlBackgroundColor).opacity(0.65)
        }
        return Color(red: 0.955, green: 0.960, blue: 0.970)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.tertiary)

                Text(column.name)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if column.isDoneColumn {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.green)
                }

                Text("\(items.count)")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.secondary)

                Spacer()

                Menu {
                    Button(action: onRenameColumn) {
                        Label("Rename", systemImage: "pencil")
                    }
                    if canDeleteColumn {
                        Button(role: .destructive, action: onDeleteColumn) {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()

                Button(action: onQuickAdd) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Add task to \(column.name)")
            }
            .padding(.horizontal, 8)
            .padding(.top, 10)
            .padding(.bottom, 2)
            .contentShape(Rectangle())
            .onDrag {
                onColumnDragStart()
                return NSItemProvider(object: "col:\(column.dragIdentifier)" as NSString)
            } preview: {
                HStack(spacing: 6) {
                    Image(systemName: "line.3.horizontal")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(column.name)
                        .font(.system(size: 12, weight: .bold))
                    Text("\(items.count)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color.accentColor.opacity(0.6), lineWidth: 1.5)
                )
            }
            .help("Drag header to reorder column")

            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(spacing: 8) {
                    if isCardDropTargeted {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.down.doc")
                                .font(.caption)
                            Text("Move to \(column.name)")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.accentColor.opacity(0.08))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(Color.accentColor.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        )
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                    }

                    ForEach(items) { item in
                        KanbanCardView(
                            todo: item,
                            columns: allColumns,
                            isSelected: selectedTask == item,
                            isBeingDragged: draggingCard == item,
                            onDragStart: {
                                draggingColumn = nil
                                draggingCard = item
                            },
                            onSelect: { onSelect(item) }
                        )
                    }

                    if items.isEmpty && !isCardDropTargeted {
                        Text("Drop tasks here")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.bottom, 10)
                .animation(.snappy(duration: 0.2), value: isCardDropTargeted)
            }
        }
        .frame(width: 265)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(columnBackground, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(
                    isCardDropTargeted || isDraggingThisColumn
                        ? Color.accentColor
                        : Color.secondary.opacity(0.12),
                    lineWidth: isCardDropTargeted || isDraggingThisColumn ? 2 : 0.8
                )
        )
        .opacity(isDraggingThisColumn ? 0.55 : 1.0)
        .onDrop(
            of: [.plainText],
            delegate: KanbanColumnDropDelegate(
                targetColumn: column,
                draggingCard: $draggingCard,
                draggingColumn: $draggingColumn,
                isCardDropTargeted: $isCardDropTargeted,
                onFinishColumnDrag: onFinishColumnDrag,
                onMoveCard: onMoveCard,
                onReorderColumn: onReorderColumn
            )
        )
    }
}

private struct KanbanColumnDropDelegate: DropDelegate {
    let targetColumn: BoardColumn
    @Binding var draggingCard: TodoItem?
    @Binding var draggingColumn: BoardColumn?
    @Binding var isCardDropTargeted: Bool
    let onFinishColumnDrag: () -> Void
    let onMoveCard: (TodoItem?, String?, BoardColumn) -> Void
    let onReorderColumn: (BoardColumn, BoardColumn) -> Void

    func dropEntered(info: DropInfo) {
        if let draggingColumn, draggingColumn != targetColumn {
            onReorderColumn(draggingColumn, targetColumn)
        } else if let draggingCard, draggingCard.statusName != targetColumn.name {
            withAnimation(.snappy(duration: 0.18)) {
                isCardDropTargeted = true
            }
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func dropExited(info: DropInfo) {
        withAnimation(.easeOut(duration: 0.15)) {
            isCardDropTargeted = false
        }
    }

    func performDrop(info: DropInfo) -> Bool {
        withAnimation(.easeOut(duration: 0.15)) {
            isCardDropTargeted = false
        }

        if draggingColumn != nil {
            onFinishColumnDrag()
            return true
        }

        if let card = draggingCard {
            onMoveCard(card, nil, targetColumn)
            draggingCard = nil
            return true
        }

        if let provider = info.itemProviders(for: [.plainText]).first {
            provider.loadObject(ofClass: NSString.self) { object, _ in
                guard let payload = object as? String else { return }
                Task { @MainActor in
                    onMoveCard(nil, payload, targetColumn)
                }
            }
            return true
        }

        return false
    }
}

#Preview {
    let col = BoardColumn(name: "IN PROGRESS", sortOrder: 1)
    KanbanColumnView(
        column: col,
        allColumns: [col],
        items: [TodoItem(title: "Fast trip search", statusName: "IN PROGRESS", isFlagged: true)],
        canDeleteColumn: true,
        selectedTask: nil,
        draggingCard: .constant(nil),
        draggingColumn: .constant(nil),
        onQuickAdd: {},
        onSelect: { _ in },
        onRenameColumn: {},
        onDeleteColumn: {},
        onColumnDragStart: {},
        onFinishColumnDrag: {},
        onMoveCard: { _, _, _ in },
        onReorderColumn: { _, _ in }
    )
    .padding()
    .frame(height: 450)
    .modelContainer(for: [TodoItem.self, BoardColumn.self], inMemory: true)
}
