import SwiftUI

enum FlowToolMode {
    case move
    case connect
}

enum FlowWorkspaceMode: String, CaseIterable {
    case builder = "Builder"
    case preview = "Preview"
}

enum DiagramSheetTarget: Identifiable {
    case create
    case rename(FlowDiagram)

    var id: String {
        switch self {
        case .create: return "create-diagram"
        case .rename(let diagram): return "rename-\(diagram.id.uuidString)"
        }
    }
}

struct FlowDottedCanvasBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    let panOffset: CGSize
    let zoomScale: CGFloat

    var body: some View {
        Canvas { context, size in
            let spacing = max(12, 22 * zoomScale)
            let dotRadius: CGFloat = 1.15
            let dotColor = colorScheme == .dark
                ? Color.white.opacity(0.11)
                : Color.black.opacity(0.11)

            let startX = panOffset.width.truncatingRemainder(dividingBy: spacing)
            let startY = panOffset.height.truncatingRemainder(dividingBy: spacing)

            var x = startX < 0 ? startX + spacing : startX
            while x < size.width {
                var y = startY < 0 ? startY + spacing : startY
                while y < size.height {
                    let rect = CGRect(x: x - dotRadius, y: y - dotRadius, width: dotRadius * 2, height: dotRadius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(dotColor))
                    y += spacing
                }
                x += spacing
            }
        }
        .background(
            colorScheme == .dark
                ? Color(nsColor: .windowBackgroundColor)
                : Color(red: 0.96, green: 0.96, blue: 0.97)
        )
    }
}

struct FlowBottomPillToolbar: View {
    @Binding var toolMode: FlowToolMode
    @Binding var connectSourceNodeId: UUID?
    @Binding var isToolboxVisible: Bool
    let workspaceMode: FlowWorkspaceMode
    let onFocusNote: () -> Void
    let onToggleToolbox: () -> Void
    let onSwitchWorkspaceMode: (FlowWorkspaceMode) -> Void

    var body: some View {
        HStack(spacing: 6) {
            Button {
                toolMode = .move
                connectSourceNodeId = nil
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Move")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(toolMode == .move ? .white : .primary)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(
                    toolMode == .move ? Color(red: 0.43, green: 0.25, blue: 0.78) : Color.clear,
                    in: Capsule()
                )
            }
            .buttonStyle(.plain)
            .help("Move and select nodes")

            Button(action: onFocusNote) {
                Image(systemName: "bubble.left")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.primary)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Add or edit note on selected node")

            Button(action: onToggleToolbox) {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(isToolboxVisible ? Color.accentColor : Color.primary)
                    .frame(width: 36, height: 36)
                    .background(
                        isToolboxVisible ? Color.accentColor.opacity(0.12) : Color.clear,
                        in: Circle()
                    )
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help(isToolboxVisible ? "Hide node toolbox" : "Show node toolbox")

            Divider()
                .frame(height: 22)
                .padding(.horizontal, 4)

            HStack(spacing: 4) {
                ForEach(FlowWorkspaceMode.allCases, id: \.self) { mode in
                    Button {
                        onSwitchWorkspaceMode(mode)
                    } label: {
                        Text(mode.rawValue)
                            .font(.subheadline.weight(workspaceMode == mode ? .semibold : .medium))
                            .foregroundStyle(workspaceMode == mode ? .primary : .secondary)
                            .padding(.horizontal, 12)
                            .frame(height: 32)
                            .background(
                                workspaceMode == mode ? Color.secondary.opacity(0.14) : Color.clear,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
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

struct FlowConnectModeBanner: View {
    let hasSourceNode: Bool
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "point.3.connected.trianglepath.dotted")
                .foregroundStyle(Color(red: 0.43, green: 0.25, blue: 0.78))

            Text(hasSourceNode
                 ? "Now click the target node to connect."
                 : "Connect mode: click the source node.")
                .font(.subheadline.weight(.medium))

            Button("Cancel", action: onCancel)
                .buttonStyle(AppSecondaryButtonStyle(height: 30, horizontalPadding: 10))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(nsColor: .textBackgroundColor), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(.secondary.opacity(0.25), lineWidth: 1)
        )
    }
}

struct FlowPreviewStepperBanner: View {
    let currentNode: FlowNode?
    let edges: [FlowEdge]
    let nodes: [FlowNode]
    let onStepEdge: (FlowEdge) -> Void
    let onRestart: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "play.circle")
                .foregroundStyle(FlowNodeKind.indicator.accentColor)

            if let current = currentNode {
                Text("Step: \(current.title)")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                let outgoing = edges.filter { $0.sourceNodeId == current.id }
                if outgoing.isEmpty {
                    Text("(End of path)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(outgoing) { edge in
                        let targetTitle = nodes.first(where: { $0.id == edge.targetNodeId })?.title ?? "Next"
                        let stepTitle = edge.label.isEmpty ? targetTitle : "\(edge.label) → \(targetTitle)"
                        Button(stepTitle) {
                            onStepEdge(edge)
                        }
                        .buttonStyle(AppSecondaryButtonStyle(height: 30, horizontalPadding: 10))
                    }
                }

                Button("Restart", action: onRestart)
                    .buttonStyle(AppSecondaryButtonStyle(height: 30, horizontalPadding: 10))
            } else {
                Text("Preview mode: click any node to start tracing.")
                    .font(.subheadline.weight(.medium))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(nsColor: .textBackgroundColor), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(.secondary.opacity(0.25), lineWidth: 1)
        )
    }
}
