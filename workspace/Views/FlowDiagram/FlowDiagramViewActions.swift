import SwiftUI
import SwiftData

extension FlowDiagramView {
    // MARK: - Gestures

    func nodeDragGesture(for node: FlowNode) -> some Gesture {
        DragGesture(coordinateSpace: .named("flowCanvas"))
            .onChanged { value in
                guard workspaceMode == .builder, toolMode == .move else { return }
                let start = dragStartPositions[node.id] ?? CGPoint(x: node.x, y: node.y)
                if dragStartPositions[node.id] == nil {
                    dragStartPositions[node.id] = start
                }
                let scale = max(zoomScale, 0.25)
                node.x = start.x + value.translation.width / scale
                node.y = start.y + value.translation.height / scale
            }
            .onEnded { _ in
                dragStartPositions.removeValue(forKey: node.id)
                activeDiagram?.updatedAt = .now
            }
    }

    var canvasPanGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                let start = panGestureStart ?? panOffset
                if panGestureStart == nil {
                    panGestureStart = start
                }
                panOffset = CGSize(
                    width: start.width + value.translation.width,
                    height: start.height + value.translation.height
                )
            }
            .onEnded { _ in
                panGestureStart = nil
                saveViewportState()
            }
    }

    // MARK: - Actions

    func loadInitialDiagram() {
        let diagram = FlowDiagramSeeder.ensureDefaultDiagramIfNeeded(for: project, in: modelContext)
        selectDiagram(diagram)
    }

    func selectDiagram(_ diagram: FlowDiagram) {
        activeDiagram = diagram
        selectedNodeId = nil
        selectedEdgeId = nil
        connectSourceNodeId = nil
        zoomScale = CGFloat(min(max(diagram.zoomScale, 0.4), 2.0))
        panOffset = CGSize(width: diagram.panOffsetX, height: diagram.panOffsetY)
        previewVisitedNodeIds = []
        previewActiveEdgeIds = []
    }

    func deleteDiagram(_ diagram: FlowDiagram) {
        let remaining = diagrams.filter { $0.id != diagram.id }
        modelContext.delete(diagram)
        if let next = remaining.first {
            selectDiagram(next)
        } else {
            let fresh = FlowDiagramSeeder.ensureDefaultDiagramIfNeeded(for: project, in: modelContext)
            selectDiagram(fresh)
        }
    }

    func handleNodeTap(_ node: FlowNode) {
        if workspaceMode == .preview {
            previewVisitedNodeIds = [node.id]
            previewActiveEdgeIds = []
            return
        }

        if toolMode == .connect {
            if let sourceId = connectSourceNodeId {
                if sourceId != node.id {
                    createEdge(from: sourceId, to: node.id)
                }
                connectSourceNodeId = nil
                toolMode = .move
            } else {
                connectSourceNodeId = node.id
            }
            return
        }

        selectedEdgeId = nil
        editingEdgeId = nil
        selectedNodeId = node.id
        focusNoteInInspector = false
    }

    func hitTestNode(at canvasPoint: CGPoint, excluding sourceId: UUID) -> FlowNode? {
        for candidate in nodes where candidate.id != sourceId {
            let fallbackBase = candidate.kind.defaultSize
            let size = nodeSizes[candidate.id]
                ?? CGSize(width: fallbackBase.width * zoomScale, height: fallbackBase.height * zoomScale)
            let centerX = candidate.x * zoomScale + panOffset.width
            let centerY = candidate.y * zoomScale + panOffset.height
            let margin = 16 * zoomScale
            let rect = CGRect(
                x: centerX - size.width / 2 - margin,
                y: centerY - size.height / 2 - margin,
                width: size.width + margin * 2,
                height: size.height + margin * 2
            )
            if rect.contains(canvasPoint) {
                return candidate
            }
        }
        return nil
    }

    func createEdge(from sourceId: UUID, to targetId: UUID, label: String = "") {
        guard let diagram = activeDiagram else { return }
        if edges.contains(where: { $0.sourceNodeId == sourceId && $0.targetNodeId == targetId }) {
            return
        }
        let edge = FlowEdge(
            sourceNodeId: sourceId,
            targetNodeId: targetId,
            label: label,
            diagram: diagram
        )
        modelContext.insert(edge)
        diagram.updatedAt = .now
        selectedNodeId = nil
        selectedEdgeId = edge.id
    }

    func addNodeAtViewportCenter(kind: FlowNodeKind) {
        guard let diagram = activeDiagram else { return }
        let baseX = (420 - panOffset.width) / max(zoomScale, 0.25)
        let baseY = (260 - panOffset.height) / max(zoomScale, 0.25)
        let offset = Double(nodes.count % 4) * 24

        let node = FlowNode(
            title: kind.defaultTitle,
            kind: kind,
            x: Double(baseX) + offset,
            y: Double(baseY) + offset,
            diagram: diagram
        )
        modelContext.insert(node)
        diagram.updatedAt = .now
        selectedEdgeId = nil
        selectedNodeId = node.id
    }

    func quickAddNode(from source: FlowNode, kind: FlowNodeKind, direction: QuickAddDirection) {
        guard let diagram = activeDiagram else { return }
        let dx: Double = direction == .right ? 280 : 0
        let dy: Double = direction == .bottom ? 170 : 0

        let newNode = FlowNode(
            title: kind.defaultTitle,
            kind: kind,
            x: source.x + dx,
            y: source.y + dy,
            diagram: diagram
        )
        modelContext.insert(newNode)

        let defaultEdgeLabel = source.kind == .decision ? "if" : ""
        let edge = FlowEdge(
            sourceNodeId: source.id,
            targetNodeId: newNode.id,
            label: defaultEdgeLabel,
            diagram: diagram
        )
        modelContext.insert(edge)
        diagram.updatedAt = .now

        selectedEdgeId = nil
        selectedNodeId = newNode.id
    }

    func duplicateNode(_ node: FlowNode) {
        guard let diagram = activeDiagram else { return }
        let copy = FlowNode(
            title: node.title,
            kind: node.kind,
            categoryLabel: node.categoryLabel,
            tagsRaw: node.tagsRaw,
            noteText: node.noteText,
            descriptionText: node.descriptionText ?? "",
            richDescriptionData: node.richDescriptionData,
            x: node.x + 40,
            y: node.y + 40,
            diagram: diagram
        )
        modelContext.insert(copy)
        diagram.updatedAt = .now
        selectedEdgeId = nil
        selectedNodeId = copy.id
    }

    func deleteNode(_ node: FlowNode) {
        if selectedNodeId == node.id {
            selectedNodeId = nil
        }
        if connectSourceNodeId == node.id {
            connectSourceNodeId = nil
        }
        for edge in edges where edge.sourceNodeId == node.id || edge.targetNodeId == node.id {
            modelContext.delete(edge)
        }
        modelContext.delete(node)
        activeDiagram?.updatedAt = .now
    }

    func deleteEdge(_ edge: FlowEdge) {
        if selectedEdgeId == edge.id {
            selectedEdgeId = nil
        }
        if editingEdgeId == edge.id {
            editingEdgeId = nil
        }
        modelContext.delete(edge)
        activeDiagram?.updatedAt = .now
    }

    func switchWorkspaceMode(to mode: FlowWorkspaceMode) {
        workspaceMode = mode
        toolMode = .move
        connectSourceNodeId = nil
        editingEdgeId = nil
        if mode == .preview {
            selectedNodeId = nil
            selectedEdgeId = nil
            startPreviewFromBeginning()
        } else {
            previewVisitedNodeIds = []
            previewActiveEdgeIds = []
        }
    }

    func startPreviewFromBeginning() {
        let entry = nodes.first(where: { $0.kind == .start }) ?? nodes.first
        if let entry {
            previewVisitedNodeIds = [entry.id]
        } else {
            previewVisitedNodeIds = []
        }
        previewActiveEdgeIds = []
    }

    func stepPreview(along edge: FlowEdge) {
        previewActiveEdgeIds.insert(edge.id)
        previewVisitedNodeIds.append(edge.targetNodeId)
    }

    func adjustZoom(by delta: CGFloat) {
        zoomScale = min(max(zoomScale + delta, 0.4), 2.0)
        saveViewportState()
    }

    func resetViewport() {
        withAnimation(.snappy(duration: 0.2)) {
            zoomScale = 1.0
            panOffset = .zero
        }
        saveViewportState()
    }

    func saveViewportState() {
        activeDiagram?.zoomScale = Double(zoomScale)
        activeDiagram?.panOffsetX = Double(panOffset.width)
        activeDiagram?.panOffsetY = Double(panOffset.height)
    }
}
