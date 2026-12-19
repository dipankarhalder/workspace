import SwiftUI
import UniformTypeIdentifiers

struct KanbanColumnDropDelegate: DropDelegate {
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
