import SwiftUI

struct NodeFramePreferenceKey: PreferenceKey {
    static var defaultValue: [UUID: CGSize] = [:]

    static func reduce(value: inout [UUID: CGSize], nextValue: () -> [UUID: CGSize]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

enum QuickAddDirection {
    case right
    case bottom
}

struct FlowNodeContextMenu: View {
    let hasNote: Bool
    let zoomScale: CGFloat
    let onEdit: () -> Void
    let onStartConnect: () -> Void
    let onEditNote: () -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Menu {
            Button(action: onEdit) {
                Label("Edit Node", systemImage: "square.and.pencil")
            }

            Button(action: onStartConnect) {
                Label("Connect To...", systemImage: "point.3.connected.trianglepath.dotted")
            }

            Button(action: onEditNote) {
                Label(hasNote ? "Edit Note" : "Add Note", systemImage: "bubble.left")
            }

            Button(action: onDuplicate) {
                Label("Duplicate", systemImage: "plus.square.on.square")
            }

            Divider()

            Button(role: .destructive, action: onDelete) {
                Label("Delete Node", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 12 * zoomScale, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 22 * zoomScale, height: 22 * zoomScale)
                .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

struct QuickAddNodeMenu: View {
    let onSelectKind: (FlowNodeKind) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Add Flow Element")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .padding(.top, 2)

            ForEach(FlowNodeKind.allCases) { kind in
                Button {
                    onSelectKind(kind)
                } label: {
                    FlowNodeKindRow(kind: kind, iconSize: 14, horizontalPadding: 8, height: 32)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(width: 200)
    }
}
