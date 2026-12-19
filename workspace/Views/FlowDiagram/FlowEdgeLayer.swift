import SwiftUI

struct ConnectionDraft {
    let sourceNodeId: UUID
    let currentPoint: CGPoint
}

struct FlowEdgeLayer: View {
    let nodes: [FlowNode]
    let edges: [FlowEdge]
    let nodeSizes: [UUID: CGSize]
    let zoomScale: CGFloat
    let panOffset: CGSize
    let selectedNodeId: UUID?
    let selectedEdgeId: UUID?
    @Binding var editingEdgeId: UUID?
    let isBuilderMode: Bool
    let highlightedEdgeIds: Set<UUID>
    let connectionDraft: ConnectionDraft?
    let onSelectEdge: (FlowEdge) -> Void

    @State private var hoveredEdgeId: UUID?
    @FocusState private var focusedEdgeId: UUID?

    private var nodesById: [UUID: FlowNode] {
        Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0) })
    }

    var body: some View {
        edgesContent()
            .onChange(of: editingEdgeId) { _, newValue in
                focusedEdgeId = newValue
            }
    }

    private func edgesContent() -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(edges) { edge in
                if let source = nodesById[edge.sourceNodeId],
                   let target = nodesById[edge.targetNodeId] {
                    let geometry = edgeGeometry(source: source, target: target)
                    let isSelectedOrActive = edge.id == selectedEdgeId
                        || edge.id == editingEdgeId
                        || edge.sourceNodeId == selectedNodeId
                        || highlightedEdgeIds.contains(edge.id)
                    let baseColor = edge.resolvedColor(sourceNode: source, targetNode: target)
                    let strokeColor: Color = (isSelectedOrActive && edge.edgeColor == .auto && baseColor == FlowEdgeColor.neutral.swiftUIColor)
                        ? FlowNodeKind.decision.accentColor
                        : baseColor
                    let lineWidth: CGFloat = (isSelectedOrActive ? 2.2 : 1.6) * max(0.8, min(zoomScale, 1.5))

                    ZStack(alignment: .topLeading) {
                        // Connector path + line arrowheads drawn with the exact same color & stroke width
                        Path { path in
                            appendOrthogonalElbowPath(
                                &path,
                                from: geometry.start,
                                to: geometry.end,
                                horizontal: geometry.isHorizontal
                            )
                            switch edge.arrowMode {
                            case .single:
                                appendLineArrow(&path, at: geometry.end, pointingIn: geometry.endAngle)
                            case .both:
                                appendLineArrow(&path, at: geometry.end, pointingIn: geometry.endAngle)
                                appendLineArrow(&path, at: geometry.start, pointingIn: geometry.startAngle)
                            case .none:
                                break
                            }
                        }
                        .stroke(
                            strokeColor,
                            style: strokeStyle(for: edge.lineStyle, lineWidth: lineWidth)
                        )
                        .contentShape(
                            Path { path in
                                appendOrthogonalElbowPath(
                                    &path,
                                    from: geometry.start,
                                    to: geometry.end,
                                    horizontal: geometry.isHorizontal
                                )
                            }.strokedPath(StrokeStyle(lineWidth: 18 * zoomScale))
                        )
                        .onHover { hovering in
                            hoveredEdgeId = hovering ? edge.id : (hoveredEdgeId == edge.id ? nil : hoveredEdgeId)
                        }
                        .onTapGesture {
                            onSelectEdge(edge)
                        }
                        .contextMenu {
                            edgeContextMenu(for: edge)
                        }

                        edgeLabelView(for: edge, at: geometry.midpoint, accentColor: strokeColor)
                    }
                }
            }

            // Live drag-and-drop connection preview line
            if let draft = connectionDraft,
               let source = nodesById[draft.sourceNodeId] {
                let previewGeo = draftGeometry(source: source, to: draft.currentPoint)
                let previewWidth = 2.0 * max(0.8, min(zoomScale, 1.5))

                Path { path in
                    appendOrthogonalElbowPath(
                        &path,
                        from: previewGeo.start,
                        to: previewGeo.end,
                        horizontal: previewGeo.isHorizontal
                    )
                    appendLineArrow(&path, at: previewGeo.end, pointingIn: previewGeo.endAngle)
                }
                .stroke(
                    Color.purple,
                    style: StrokeStyle(
                        lineWidth: previewWidth,
                        lineCap: .round,
                        lineJoin: .round,
                        dash: [6 * zoomScale, 4 * zoomScale]
                    )
                )
                .allowsHitTesting(false)
            }
        }
    }

    private func strokeStyle(for style: FlowEdgeLineStyle, lineWidth: CGFloat) -> StrokeStyle {
        switch style {
        case .solid:
            return StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        case .dashed:
            return StrokeStyle(
                lineWidth: lineWidth,
                lineCap: .round,
                lineJoin: .round,
                dash: [7 * zoomScale, 5 * zoomScale]
            )
        }
    }

    @ViewBuilder
    private func edgeLabelView(for edge: FlowEdge, at midpoint: CGPoint, accentColor: Color) -> some View {
        let trimmedLabel = edge.label.trimmingCharacters(in: .whitespacesAndNewlines)
        let isEditing = isBuilderMode && editingEdgeId == edge.id
        let isVisible = !trimmedLabel.isEmpty
            || edge.id == selectedEdgeId
            || hoveredEdgeId == edge.id
            || isEditing

        if isEditing {
            TextField(
                "Label",
                text: Binding(
                    get: { edge.label },
                    set: { edge.label = $0 }
                )
            )
            .textFieldStyle(.plain)
            .font(.system(size: 11.5 * zoomScale, weight: .medium))
            .multilineTextAlignment(.center)
            .focused($focusedEdgeId, equals: edge.id)
            .onSubmit {
                editingEdgeId = nil
            }
            .onExitCommand {
                editingEdgeId = nil
            }
            .frame(minWidth: 74 * zoomScale, maxWidth: 160 * zoomScale)
            .padding(.horizontal, 10 * zoomScale)
            .padding(.vertical, 5 * zoomScale)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6 * zoomScale))
            .overlay(
                RoundedRectangle(cornerRadius: 6 * zoomScale)
                    .strokeBorder(accentColor, lineWidth: max(1.2, 1.5 * zoomScale))
            )
            .position(midpoint)
        } else if isVisible {
            Button {
                onSelectEdge(edge)
                if isBuilderMode {
                    editingEdgeId = edge.id
                }
            } label: {
                Text(trimmedLabel.isEmpty ? "+ Label" : trimmedLabel)
                    .font(.system(size: 11.5 * zoomScale, weight: .medium))
                    .foregroundStyle(trimmedLabel.isEmpty ? .secondary : .primary)
                    .padding(.horizontal, 9 * zoomScale)
                    .padding(.vertical, 4 * zoomScale)
                    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6 * zoomScale))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6 * zoomScale)
                            .strokeBorder(
                                edge.id == selectedEdgeId ? accentColor : Color.secondary.opacity(0.28),
                                lineWidth: (edge.id == selectedEdgeId ? 1.4 : 1.0) * max(0.85, min(zoomScale, 1.4))
                            )
                    )
            }
            .buttonStyle(.plain)
            .contextMenu {
                edgeContextMenu(for: edge)
            }
            .help("Click to edit connector label")
            .position(midpoint)
        }
    }

    @ViewBuilder
    private func edgeContextMenu(for edge: FlowEdge) -> some View {
        Button {
            onSelectEdge(edge)
            editingEdgeId = edge.id
        } label: {
            Label("Edit Label", systemImage: "pencil")
        }

        Menu("Line Style") {
            ForEach(FlowEdgeLineStyle.allCases) { style in
                Button {
                    edge.lineStyle = style
                } label: {
                    if edge.lineStyle == style {
                        Label(style.displayName, systemImage: "checkmark")
                    } else {
                        Text(style.displayName)
                    }
                }
            }
        }

        Menu("Arrow Type") {
            ForEach(FlowEdgeArrowMode.allCases) { mode in
                Button {
                    edge.arrowMode = mode
                } label: {
                    if edge.arrowMode == mode {
                        Label(mode.displayName, systemImage: "checkmark")
                    } else {
                        Text(mode.displayName)
                    }
                }
            }
        }

        Menu("Line Color") {
            ForEach(FlowEdgeColor.allCases) { color in
                Button {
                    edge.edgeColor = color
                } label: {
                    if edge.edgeColor == color {
                        Label(color.displayName, systemImage: "checkmark")
                    } else {
                        Text(color.displayName)
                    }
                }
            }
        }
    }

    private func screenCenter(for node: FlowNode) -> CGPoint {
        CGPoint(
            x: node.x * zoomScale + panOffset.width,
            y: node.y * zoomScale + panOffset.height
        )
    }

    private func size(for node: FlowNode) -> CGSize {
        if let measured = nodeSizes[node.id] {
            return measured
        }
        let base = node.kind.isPillStyle ? CGSize(width: 170, height: 54) : CGSize(width: 220, height: 96)
        return CGSize(width: base.width * zoomScale, height: base.height * zoomScale)
    }

    private func edgeGeometry(source: FlowNode, target: FlowNode) -> EdgeGeometry {
        let sSize = size(for: source)
        let tSize = size(for: target)

        let sCenter = screenCenter(for: source)
        let tCenter = screenCenter(for: target)
        let dx = tCenter.x - sCenter.x
        let dy = tCenter.y - sCenter.y

        if abs(dx) > abs(dy) * 0.75 && abs(dx) > 40 * zoomScale {
            if dx >= 0 {
                let start = CGPoint(x: sCenter.x + sSize.width / 2, y: sCenter.y)
                let end = CGPoint(x: tCenter.x - tSize.width / 2 - 2 * zoomScale, y: tCenter.y)
                return EdgeGeometry(start: start, end: end, isHorizontal: true, startAngle: .pi, endAngle: 0)
            } else {
                let start = CGPoint(x: sCenter.x - sSize.width / 2, y: sCenter.y)
                let end = CGPoint(x: tCenter.x + tSize.width / 2 + 2 * zoomScale, y: tCenter.y)
                return EdgeGeometry(start: start, end: end, isHorizontal: true, startAngle: 0, endAngle: .pi)
            }
        } else {
            if dy >= 0 {
                let start = CGPoint(x: sCenter.x, y: sCenter.y + sSize.height / 2)
                let end = CGPoint(x: tCenter.x, y: tCenter.y - tSize.height / 2 - 2 * zoomScale)
                return EdgeGeometry(start: start, end: end, isHorizontal: false, startAngle: -.pi / 2, endAngle: .pi / 2)
            } else {
                let start = CGPoint(x: sCenter.x, y: sCenter.y - sSize.height / 2)
                let end = CGPoint(x: tCenter.x, y: tCenter.y + tSize.height / 2 + 2 * zoomScale)
                return EdgeGeometry(start: start, end: end, isHorizontal: false, startAngle: .pi / 2, endAngle: -.pi / 2)
            }
        }
    }

    private func draftGeometry(source: FlowNode, to point: CGPoint) -> EdgeGeometry {
        let sSize = size(for: source)
        let sCenter = screenCenter(for: source)
        let dx = point.x - sCenter.x
        let dy = point.y - sCenter.y

        if abs(dx) > abs(dy) * 0.75 {
            if dx >= 0 {
                let start = CGPoint(x: sCenter.x + sSize.width / 2, y: sCenter.y)
                return EdgeGeometry(start: start, end: point, isHorizontal: true, startAngle: .pi, endAngle: 0)
            } else {
                let start = CGPoint(x: sCenter.x - sSize.width / 2, y: sCenter.y)
                return EdgeGeometry(start: start, end: point, isHorizontal: true, startAngle: 0, endAngle: .pi)
            }
        } else {
            if dy >= 0 {
                let start = CGPoint(x: sCenter.x, y: sCenter.y + sSize.height / 2)
                return EdgeGeometry(start: start, end: point, isHorizontal: false, startAngle: -.pi / 2, endAngle: .pi / 2)
            } else {
                let start = CGPoint(x: sCenter.x, y: sCenter.y - sSize.height / 2)
                return EdgeGeometry(start: start, end: point, isHorizontal: false, startAngle: .pi / 2, endAngle: -.pi / 2)
            }
        }
    }

    private func appendOrthogonalElbowPath(_ path: inout Path, from start: CGPoint, to end: CGPoint, horizontal: Bool) {
        path.move(to: start)
        let maxR = 14 * zoomScale

        if horizontal {
            let midX = (start.x + end.x) / 2
            let dy = end.y - start.y
            if abs(dy) < 4 * zoomScale {
                path.addLine(to: end)
                return
            }
            let r = min(maxR, abs(midX - start.x), abs(end.x - midX), abs(dy) / 2)
            let p1 = CGPoint(x: midX, y: start.y)
            let p2 = CGPoint(x: midX, y: end.y)
            path.addArc(tangent1End: p1, tangent2End: p2, radius: max(0, r))
            path.addArc(tangent1End: p2, tangent2End: end, radius: max(0, r))
            path.addLine(to: end)
        } else {
            let midY = (start.y + end.y) / 2
            let dx = end.x - start.x
            if abs(dx) < 4 * zoomScale {
                path.addLine(to: end)
                return
            }
            let r = min(maxR, abs(midY - start.y), abs(end.y - midY), abs(dx) / 2)
            let p1 = CGPoint(x: start.x, y: midY)
            let p2 = CGPoint(x: end.x, y: midY)
            path.addArc(tangent1End: p1, tangent2End: p2, radius: max(0, r))
            path.addArc(tangent1End: p2, tangent2End: end, radius: max(0, r))
            path.addLine(to: end)
        }
    }

    /// Appends an open line-stroked chevron arrowhead so the arrow matches the exact stroke color and weight of the line.
    private func appendLineArrow(_ path: inout Path, at tip: CGPoint, pointingIn angle: CGFloat) {
        let length = 8.5 * max(0.85, min(zoomScale, 1.5))
        let spread: CGFloat = .pi / 5.2
        let p1 = CGPoint(
            x: tip.x - length * cos(angle - spread),
            y: tip.y - length * sin(angle - spread)
        )
        let p2 = CGPoint(
            x: tip.x - length * cos(angle + spread),
            y: tip.y - length * sin(angle + spread)
        )

        path.move(to: p1)
        path.addLine(to: tip)
        path.addLine(to: p2)
    }
}

private struct EdgeGeometry {
    let start: CGPoint
    let end: CGPoint
    let isHorizontal: Bool
    let startAngle: CGFloat
    let endAngle: CGFloat

    var midpoint: CGPoint {
        CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
    }
}
