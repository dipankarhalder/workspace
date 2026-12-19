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

struct FlowNodeCardView<DragGestureType: Gesture>: View {
    @Environment(\.colorScheme) private var colorScheme

    let node: FlowNode
    let zoomScale: CGFloat
    let isSelected: Bool
    let isConnectSource: Bool
    let isDropTarget: Bool
    let isPreviewHighlighted: Bool
    let isBuilderMode: Bool
    let isConnectionDragging: Bool
    let dragGesture: DragGestureType
    let onSelect: () -> Void
    let onEdit: () -> Void
    let onDuplicate: () -> Void
    let onStartConnect: () -> Void
    let onEditNote: () -> Void
    let onDelete: () -> Void
    let onQuickAdd: (FlowNodeKind, QuickAddDirection) -> Void
    let onConnectionDragChanged: (CGPoint) -> Void
    let onConnectionDragEnded: (CGPoint) -> Void

    @State private var isHovered = false
    @State private var quickAddDirection: QuickAddDirection?

    private var borderColor: Color {
        if isDropTarget || isConnectSource {
            return .purple
        }
        if isSelected || isPreviewHighlighted {
            return FlowNodeKind.decision.accentColor
        }
        if isHovered {
            return node.kind.accentColor.opacity(0.65)
        }
        return Color.secondary.opacity(0.22)
    }

    private var borderWidth: CGFloat {
        let base: CGFloat = (isDropTarget || isSelected || isConnectSource || isPreviewHighlighted) ? 1.8 : 1.0
        return base * max(0.85, min(zoomScale, 1.4))
    }

    private var showPorts: Bool {
        isBuilderMode && (isHovered || isSelected || isConnectionDragging)
    }

    private var showQuickAdd: Bool {
        isBuilderMode && (isHovered || isSelected || quickAddDirection != nil) && !isConnectionDragging
    }

    private var portPad: CGFloat {
        44 * zoomScale
    }

    var body: some View {
        ZStack(alignment: .center) {
            // Core interactive node surface (card or pill)
            nodeSurface
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: NodeFramePreferenceKey.self,
                            value: [node.id: geo.size]
                        )
                    }
                )
                .contentShape(Rectangle())
                .onTapGesture(perform: onSelect)
                .gesture(dragGesture)
                // Connection drag ports along the 4 edges of the node surface
                .overlay(alignment: .top) {
                    if showPorts {
                        connectionPort()
                            .offset(y: -5.5 * zoomScale)
                    }
                }
                .overlay(alignment: .trailing) {
                    if showPorts {
                        connectionPort()
                            .offset(x: 5.5 * zoomScale)
                    }
                }
                .overlay(alignment: .bottom) {
                    if showPorts {
                        connectionPort()
                            .offset(y: 5.5 * zoomScale)
                    }
                }
                .overlay(alignment: .leading) {
                    if showPorts {
                        connectionPort()
                            .offset(x: -5.5 * zoomScale)
                    }
                }
                // Quick-add "+" dropdown menus positioned inside the hoverable padded frame
                .overlay(alignment: .trailing) {
                    if showQuickAdd {
                        quickAddPort(direction: .right)
                            .offset(x: 36 * zoomScale)
                    }
                }
                .overlay(alignment: .bottom) {
                    if showQuickAdd {
                        quickAddPort(direction: .bottom)
                            .offset(y: 36 * zoomScale)
                    }
                }
                // Comment icon badge at top-right corner (notification-counter style)
                .overlay(alignment: .topTrailing) {
                    let trimmedNote = node.noteText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmedNote.isEmpty {
                        Button(action: onEditNote) {
                            Image(systemName: "bubble.left")
                                .font(.system(size: 11 * zoomScale, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 24 * zoomScale, height: 24 * zoomScale)
                                .background(Color(red: 0.25, green: 0.62, blue: 0.42), in: Circle())
                                .overlay(
                                    Circle()
                                        .strokeBorder(Color(nsColor: .windowBackgroundColor), lineWidth: max(1.5, 1.8 * zoomScale))
                                )
                        }
                        .buttonStyle(.plain)
                        .offset(x: 8 * zoomScale, y: -10 * zoomScale)
                        .help(trimmedNote)
                    }
                }
        }
        // Real layout padding around the node so ports and "+" stay inside the hover & hit-test zone
        .padding(portPad)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
    }

    @ViewBuilder
    private var nodeSurface: some View {
        if node.kind.isPillStyle {
            pillBody
        } else {
            cardBody
        }
    }

    private var cardBody: some View {
        let radius = 14 * zoomScale
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        return HStack(spacing: 10 * zoomScale) {
            Image(systemName: node.kind.systemImage)
                .font(.system(size: 15 * zoomScale, weight: .semibold))
                .foregroundStyle(node.kind.accentColor)

            Text(node.title.isEmpty ? node.kind.displayName : node.title)
                .font(.system(size: 13.5 * zoomScale, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 8 * zoomScale)

            if isBuilderMode {
                nodeMenu
            }
        }
        .padding(.horizontal, 14 * zoomScale)
        .padding(.vertical, 22 * zoomScale)
        .frame(minWidth: 220 * zoomScale, maxWidth: 220 * zoomScale, minHeight: 96 * zoomScale, alignment: .leading)
        .background {
            ZStack {
                Color(nsColor: .textBackgroundColor)
                node.kind.headerBackground(for: colorScheme)
            }
        }
        .clipShape(shape)
        .overlay(
            shape
                .strokeBorder(borderColor, lineWidth: borderWidth)
        )
    }

    private var pillBody: some View {
        HStack(spacing: 8 * zoomScale) {
            Image(systemName: node.kind.systemImage)
                .font(.system(size: 14 * zoomScale, weight: .semibold))
                .foregroundStyle(node.kind.accentColor)

            Text(node.title.isEmpty ? node.kind.defaultTitle : node.title)
                .font(.system(size: 13.5 * zoomScale, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)

            if isBuilderMode && (isHovered || isSelected) {
                nodeMenu
            }
        }
        .padding(.horizontal, 16 * zoomScale)
        .padding(.vertical, 14 * zoomScale)
        .frame(minHeight: 54 * zoomScale)
        .background(Color(nsColor: .textBackgroundColor), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(borderColor, lineWidth: borderWidth)
        )
    }

    private var nodeMenu: some View {
        Menu {
            Button(action: onEdit) {
                Label("Edit Node", systemImage: "square.and.pencil")
            }

            Button(action: onStartConnect) {
                Label("Connect To...", systemImage: "point.3.connected.trianglepath.dotted")
            }

            Button(action: onEditNote) {
                Label(node.noteText.isEmpty ? "Add Note" : "Edit Note", systemImage: "bubble.left")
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

    private func connectionPort() -> some View {
        let size = 11 * zoomScale
        return Circle()
            .fill(Color(nsColor: .textBackgroundColor))
            .frame(width: size, height: size)
            .overlay(
                Circle()
                    .strokeBorder(node.kind.accentColor, lineWidth: max(1.5, 1.8 * zoomScale))
            )
            .contentShape(Circle().inset(by: -8 * zoomScale))
            .highPriorityGesture(
                DragGesture(coordinateSpace: .named("flowCanvas"))
                    .onChanged { value in
                        onConnectionDragChanged(value.location)
                    }
                    .onEnded { value in
                        onConnectionDragEnded(value.location)
                    }
            )
            .help("Drag to connect to another node")
    }

    private func quickAddPort(direction: QuickAddDirection) -> some View {
        let diameter = 24 * zoomScale
        return Button {
            quickAddDirection = direction
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 12 * zoomScale, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: diameter, height: diameter)
                .background(Color(nsColor: .textBackgroundColor), in: Circle())
                .overlay(
                    Circle()
                        .strokeBorder(
                            Color.secondary.opacity(0.6),
                            style: StrokeStyle(lineWidth: max(1.0, 1.2 * zoomScale), dash: [3 * zoomScale, 3 * zoomScale])
                        )
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help("Add connected node")
        .popover(
            isPresented: Binding(
                get: { quickAddDirection == direction },
                set: { isPresented in
                    if !isPresented {
                        quickAddDirection = nil
                    }
                }
            ),
            arrowEdge: direction == .right ? .leading : .top
        ) {
            QuickAddNodeMenu { kind in
                quickAddDirection = nil
                onQuickAdd(kind, direction)
            }
        }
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
                    HStack(spacing: 10) {
                        Image(systemName: kind.systemImage)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(kind.accentColor)
                            .frame(width: 20, height: 20)

                        Text(kind.displayName)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)

                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .contentShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(width: 200)
    }
}
