import SwiftUI

enum FlowToolboxPlacement {
    case left
    case bottom
}

struct FlowDiagramLeftToolbox: View {
    let sidebarWidth: CGFloat
    let currentPosition: CGPoint
    @Binding var sidebarShowsText: Bool
    @Binding var toolboxPlacement: FlowToolboxPlacement
    @Binding var sidebarCustomPosition: CGPoint?
    @Binding var sidebarDragStart: CGPoint?
    let onAddNode: (FlowNodeKind) -> Void

    private var dragHandleGesture: some Gesture {
        DragGesture(coordinateSpace: .named("flowCanvasArea"))
            .onChanged { value in
                let start = sidebarDragStart ?? currentPosition
                if sidebarDragStart == nil {
                    sidebarDragStart = start
                }
                sidebarCustomPosition = CGPoint(
                    x: start.x + value.translation.width,
                    y: start.y + value.translation.height
                )
            }
            .onEnded { _ in
                sidebarDragStart = nil
            }
    }

    var body: some View {
        VStack(alignment: sidebarShowsText ? .leading : .center, spacing: 4) {
            if sidebarShowsText {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                        .highPriorityGesture(dragHandleGesture)
                        .help("Drag to move sidebar anywhere")

                    Text("NODES")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .contentShape(Rectangle())
                        .highPriorityGesture(dragHandleGesture)

                    Spacer(minLength: 2)

                    Button {
                        withAnimation(.snappy(duration: 0.18)) {
                            sidebarShowsText = false
                        }
                    } label: {
                        Image(systemName: "chevron.left.2")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 24)
                            .contentShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .help("Collapse labels")

                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            toolboxPlacement = .bottom
                        }
                    } label: {
                        Image(systemName: "arrow.down.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 24)
                            .contentShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .help("Move toolbox to bottom beside navigation")
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 2)

                ForEach(FlowNodeKind.allCases) { kind in
                    ToolboxNodeButton(kind: kind, showsLabel: true, tooltipEdge: .trailing) {
                        onAddNode(kind)
                    }
                }
            } else {
                Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 34, height: 24)
                    .contentShape(Rectangle())
                    .highPriorityGesture(dragHandleGesture)
                    .help("Drag to move sidebar anywhere")

                ToolboxActionTooltipButton(
                    systemImage: "chevron.right.2",
                    tooltip: "Show labels",
                    tooltipEdge: .trailing
                ) {
                    withAnimation(.snappy(duration: 0.18)) {
                        sidebarShowsText = true
                    }
                }

                Divider()
                    .frame(width: 24)

                ForEach(FlowNodeKind.allCases) { kind in
                    ToolboxNodeButton(kind: kind, showsLabel: false, tooltipEdge: .trailing) {
                        onAddNode(kind)
                    }
                }

                Divider()
                    .frame(width: 24)

                ToolboxActionTooltipButton(
                    systemImage: "arrow.down.right",
                    tooltip: "Move to bottom",
                    tooltipEdge: .trailing
                ) {
                    withAnimation(.snappy(duration: 0.2)) {
                        toolboxPlacement = .bottom
                    }
                }
            }
        }
        .padding(7)
        .frame(width: sidebarWidth)
        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.secondary.opacity(0.24), lineWidth: 1)
        )
    }
}

struct FlowDiagramBottomToolbox: View {
    @Binding var toolboxPlacement: FlowToolboxPlacement
    let onAddNode: (FlowNodeKind) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(FlowNodeKind.allCases) { kind in
                ToolboxNodeButton(kind: kind, showsLabel: false, tooltipEdge: .top) {
                    onAddNode(kind)
                }
            }

            Divider()
                .frame(height: 22)
                .padding(.horizontal, 2)

            ToolboxActionTooltipButton(
                systemImage: "arrow.up.left",
                tooltip: "Move to left"
            ) {
                withAnimation(.snappy(duration: 0.2)) {
                    toolboxPlacement = .left
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(nsColor: .textBackgroundColor), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(.secondary.opacity(0.24), lineWidth: 1)
        )
    }
}

private struct ToolboxNodeButton: View {
    let kind: FlowNodeKind
    let showsLabel: Bool
    var tooltipEdge: Edge = .top
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            if showsLabel {
                FlowNodeKindRow(kind: kind, iconSize: 13, horizontalPadding: 8, height: 32, isHovered: isHovered)
            } else {
                Image(systemName: kind.systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(kind.accentColor)
                    .frame(width: 34, height: 34)
                    .background(
                        isHovered ? Color.secondary.opacity(0.12) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 8)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .buttonStyle(.plain)
        .overlay(alignment: tooltipEdge == .trailing ? .leading : .top) {
            if !showsLabel && isHovered {
                BlackToolboxTooltip(text: kind.displayName)
                    .offset(
                        x: tooltipEdge == .trailing ? 44 : 0,
                        y: tooltipEdge == .top ? -38 : 0
                    )
            }
        }
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
    }
}

private struct ToolboxActionTooltipButton: View {
    let systemImage: String
    let tooltip: String
    var tooltipEdge: Edge = .top
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 34, height: 34)
                .background(
                    isHovered ? Color.secondary.opacity(0.12) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 8)
                )
                .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .overlay(alignment: tooltipEdge == .trailing ? .leading : .top) {
            if isHovered {
                BlackToolboxTooltip(text: tooltip)
                    .offset(
                        x: tooltipEdge == .trailing ? 44 : 0,
                        y: tooltipEdge == .top ? -38 : 0
                    )
            }
        }
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
    }
}

private struct BlackToolboxTooltip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.medium))
            .foregroundStyle(.white)
            .fixedSize()
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Color.black, in: RoundedRectangle(cornerRadius: 6))
            .allowsHitTesting(false)
    }
}
