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

    @State var hoveredEdgeId: UUID?
    @FocusState var focusedEdgeId: UUID?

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
}
