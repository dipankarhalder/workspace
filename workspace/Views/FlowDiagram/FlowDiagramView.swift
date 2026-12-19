import SwiftUI
import SwiftData

struct FlowDiagramView: View {
    @Environment(\.modelContext) var modelContext

    let project: Project
    let onBack: () -> Void

    @State var activeDiagram: FlowDiagram?
    @State var toolMode: FlowToolMode = .move
    @State var workspaceMode: FlowWorkspaceMode = .builder
    @State var selectedNodeId: UUID?
    @State var selectedEdgeId: UUID?
    @State var editingEdgeId: UUID?
    @State var connectSourceNodeId: UUID?
    @State var connectionDraft: ConnectionDraft?
    @State var connectionDropTargetNodeId: UUID?
    @State var focusNoteInInspector = false
    @State var isToolboxVisible = true
    @State var toolboxPlacement: FlowToolboxPlacement = .left
    @State var sidebarShowsText = true
    @State var sidebarCustomPosition: CGPoint?
    @State var sidebarDragStart: CGPoint?
    @State var diagramSheetTarget: DiagramSheetTarget?
    @State var diagramPendingDeletion: FlowDiagram?

    @State var nodeSizes: [UUID: CGSize] = [:]
    @State var dragStartPositions: [UUID: CGPoint] = [:]
    @State var panGestureStart: CGSize?
    @State var panOffset: CGSize = .zero
    @State var zoomScale: CGFloat = 1.0

    // Interactive Preview trace state
    @State var previewVisitedNodeIds: [UUID] = []
    @State var previewActiveEdgeIds: Set<UUID> = []

    var diagrams: [FlowDiagram] {
        project.flowDiagrams.sorted { $0.createdAt < $1.createdAt }
    }

    var nodes: [FlowNode] {
        (activeDiagram?.nodes ?? []).sorted { $0.createdAt < $1.createdAt }
    }

    var edges: [FlowEdge] {
        (activeDiagram?.edges ?? []).sorted { $0.createdAt < $1.createdAt }
    }

    private var selectedNode: FlowNode? {
        guard let selectedNodeId else { return nil }
        return nodes.first { $0.id == selectedNodeId }
    }

    private var selectedEdge: FlowEdge? {
        guard let selectedEdgeId else { return nil }
        return edges.first { $0.id == selectedEdgeId }
    }

    private var previewCurrentNode: FlowNode? {
        guard let currentId = previewVisitedNodeIds.last else { return nil }
        return nodes.first { $0.id == currentId }
    }

    private var isShowingDeleteDiagramAlert: Binding<Bool> {
        Binding(
            get: { diagramPendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    diagramPendingDeletion = nil
                }
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            FlowDiagramHeaderBar(
                projectName: project.name,
                nodeCount: nodes.count,
                edgeCount: edges.count,
                diagrams: diagrams,
                activeDiagram: activeDiagram,
                zoomScale: zoomScale,
                onBack: onBack,
                onSelectDiagram: selectDiagram,
                onCreateDiagram: { diagramSheetTarget = .create },
                onRenameDiagram: { diagramSheetTarget = .rename($0) },
                onDeleteDiagram: { diagramPendingDeletion = $0 },
                onAdjustZoom: adjustZoom,
                onResetViewport: resetViewport
            )

            HStack(spacing: 0) {
                canvasArea
                inspectorSidebar
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            loadInitialDiagram()
        }
        .sheet(item: $diagramSheetTarget) { target in
            diagramSheet(for: target)
        }
        .alert(
            "Delete Flow Diagram",
            isPresented: isShowingDeleteDiagramAlert,
            presenting: diagramPendingDeletion
        ) { diagram in
            Button("Cancel", role: .cancel) {
                diagramPendingDeletion = nil
            }
            Button("Delete", role: .destructive) {
                deleteDiagram(diagram)
                diagramPendingDeletion = nil
            }
        } message: { diagram in
            Text("Are you sure you want to delete \"\(diagram.name)\" and all of its nodes and connections?")
        }
    }

    private var canvasArea: some View {
        ZStack {
            FlowDottedCanvasBackground(panOffset: panOffset, zoomScale: zoomScale)

            ZStack(alignment: .topLeading) {
                FlowEdgeLayer(
                    nodes: nodes,
                    edges: edges,
                    nodeSizes: nodeSizes,
                    zoomScale: zoomScale,
                    panOffset: panOffset,
                    selectedNodeId: workspaceMode == .builder ? selectedNodeId : previewCurrentNode?.id,
                    selectedEdgeId: selectedEdgeId,
                    editingEdgeId: $editingEdgeId,
                    isBuilderMode: workspaceMode == .builder,
                    highlightedEdgeIds: workspaceMode == .preview ? previewActiveEdgeIds : [],
                    connectionDraft: connectionDraft,
                    onSelectEdge: { edge in
                        guard workspaceMode == .builder else { return }
                        selectedNodeId = nil
                        selectedEdgeId = edge.id
                    }
                )

                ForEach(nodes) { node in
                    FlowNodeCardView(
                        node: node,
                        zoomScale: zoomScale,
                        isSelected: selectedNodeId == node.id,
                        isConnectSource: connectSourceNodeId == node.id,
                        isDropTarget: connectionDropTargetNodeId == node.id,
                        isPreviewHighlighted: workspaceMode == .preview && previewVisitedNodeIds.contains(node.id),
                        isBuilderMode: workspaceMode == .builder,
                        isConnectionDragging: connectionDraft != nil,
                        dragGesture: nodeDragGesture(for: node),
                        onSelect: {
                            handleNodeTap(node)
                        },
                        onEdit: {
                            selectedEdgeId = nil
                            editingEdgeId = nil
                            selectedNodeId = node.id
                            focusNoteInInspector = false
                        },
                        onDuplicate: {
                            duplicateNode(node)
                        },
                        onStartConnect: {
                            toolMode = .connect
                            connectSourceNodeId = node.id
                            selectedNodeId = node.id
                            selectedEdgeId = nil
                            editingEdgeId = nil
                        },
                        onEditNote: {
                            selectedEdgeId = nil
                            editingEdgeId = nil
                            selectedNodeId = node.id
                            focusNoteInInspector = true
                        },
                        onDelete: {
                            deleteNode(node)
                        },
                        onQuickAdd: { kind, direction in
                            quickAddNode(from: node, kind: kind, direction: direction)
                        },
                        onConnectionDragChanged: { canvasPoint in
                            connectionDraft = ConnectionDraft(sourceNodeId: node.id, currentPoint: canvasPoint)
                            connectionDropTargetNodeId = hitTestNode(at: canvasPoint, excluding: node.id)?.id
                        },
                        onConnectionDragEnded: { canvasPoint in
                            if let target = hitTestNode(at: canvasPoint, excluding: node.id) {
                                createEdge(from: node.id, to: target.id)
                            }
                            connectionDraft = nil
                            connectionDropTargetNodeId = nil
                        }
                    )
                    .position(
                        x: node.x * zoomScale + panOffset.width,
                        y: node.y * zoomScale + panOffset.height
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .coordinateSpace(name: "flowCanvas")
            .onPreferenceChange(NodeFramePreferenceKey.self) { sizes in
                nodeSizes = sizes
            }

            VStack {
                if workspaceMode == .builder && toolMode == .connect {
                    FlowConnectModeBanner(hasSourceNode: connectSourceNodeId != nil) {
                        toolMode = .move
                        connectSourceNodeId = nil
                    }
                    .padding(.top, 14)
                } else if workspaceMode == .preview {
                    FlowPreviewStepperBanner(
                        currentNode: previewCurrentNode,
                        edges: edges,
                        nodes: nodes,
                        onStepEdge: stepPreview,
                        onRestart: startPreviewFromBeginning
                    )
                    .padding(.top, 14)
                }
                Spacer()
            }

            if workspaceMode == .builder && isToolboxVisible && toolboxPlacement == .left {
                GeometryReader { canvasGeo in
                    let sidebarWidth: CGFloat = sidebarShowsText ? 148 : 50
                    let defaultPos = CGPoint(x: 16 + sidebarWidth / 2, y: canvasGeo.size.height / 2)
                    let rawPos = sidebarCustomPosition ?? defaultPos
                    let clampedX = min(
                        max(rawPos.x, sidebarWidth / 2 + 12),
                        max(sidebarWidth / 2 + 12, canvasGeo.size.width - sidebarWidth / 2 - 12)
                    )
                    let clampedY = min(
                        max(rawPos.y, 170),
                        max(170, canvasGeo.size.height - 170)
                    )

                    FlowDiagramLeftToolbox(
                        sidebarWidth: sidebarWidth,
                        currentPosition: CGPoint(x: clampedX, y: clampedY),
                        sidebarShowsText: $sidebarShowsText,
                        toolboxPlacement: $toolboxPlacement,
                        sidebarCustomPosition: $sidebarCustomPosition,
                        sidebarDragStart: $sidebarDragStart,
                        onAddNode: addNodeAtViewportCenter
                    )
                    .position(x: clampedX, y: clampedY)
                }
            }

            VStack {
                Spacer()
                HStack(spacing: 10) {
                    if workspaceMode == .builder && isToolboxVisible && toolboxPlacement == .bottom {
                        FlowDiagramBottomToolbox(
                            toolboxPlacement: $toolboxPlacement,
                            onAddNode: addNodeAtViewportCenter
                        )
                    }
                    FlowBottomPillToolbar(
                        toolMode: $toolMode,
                        connectSourceNodeId: $connectSourceNodeId,
                        isToolboxVisible: $isToolboxVisible,
                        workspaceMode: workspaceMode,
                        onFocusNote: {
                            workspaceMode = .builder
                            if selectedNode != nil {
                                focusNoteInInspector = true
                            } else if let first = nodes.first {
                                selectedNodeId = first.id
                                focusNoteInInspector = true
                            }
                        },
                        onToggleToolbox: {
                            workspaceMode = .builder
                            withAnimation(.snappy(duration: 0.18)) {
                                isToolboxVisible.toggle()
                            }
                        },
                        onSwitchWorkspaceMode: switchWorkspaceMode
                    )
                }
                .padding(.bottom, 20)
            }
        }
        .coordinateSpace(name: "flowCanvasArea")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .contentShape(Rectangle())
        .onTapGesture {
            selectedNodeId = nil
            selectedEdgeId = nil
            editingEdgeId = nil
            focusNoteInInspector = false
            if toolMode == .connect {
                connectSourceNodeId = nil
            }
        }
        .gesture(canvasPanGesture)
    }

    @ViewBuilder
    private var inspectorSidebar: some View {
        if workspaceMode == .builder {
            if let node = selectedNode {
                FlowNodeInspectorPanel(
                    node: node,
                    allNodes: nodes,
                    outgoingEdges: edges.filter { $0.sourceNodeId == node.id },
                    focusNoteOnAppear: focusNoteInInspector,
                    onSelectEdge: { edge in
                        selectedNodeId = nil
                        selectedEdgeId = edge.id
                    },
                    onDeleteEdge: deleteEdge,
                    onStartConnect: {
                        toolMode = .connect
                        connectSourceNodeId = node.id
                    },
                    onDuplicate: { duplicateNode(node) },
                    onDelete: { deleteNode(node) },
                    onClose: {
                        selectedNodeId = nil
                        focusNoteInInspector = false
                    }
                )
                .id(node.id)
            } else if let edge = selectedEdge {
                let sourceNode = nodes.first(where: { $0.id == edge.sourceNodeId })
                let targetNode = nodes.first(where: { $0.id == edge.targetNodeId })
                FlowEdgeInspectorPanel(
                    edge: edge,
                    sourceTitle: sourceNode?.title ?? "Source",
                    targetTitle: targetNode?.title ?? "Target",
                    resolvedAutoColor: edge.resolvedColor(sourceNode: sourceNode, targetNode: targetNode),
                    onDelete: { deleteEdge(edge) },
                    onClose: { selectedEdgeId = nil }
                )
            }
        }
    }

    @ViewBuilder
    private func diagramSheet(for target: DiagramSheetTarget) -> some View {
        switch target {
        case .create:
            FlowDiagramNameSheet(title: "New Flow Diagram", confirmLabel: "Create") { name in
                let diagram = FlowDiagram(name: name, project: project)
                modelContext.insert(diagram)
                let start = FlowNode(
                    title: "Start flow",
                    kind: .start,
                    x: 240,
                    y: 160,
                    diagram: diagram
                )
                modelContext.insert(start)
                selectDiagram(diagram)
            }

        case .rename(let diagram):
            FlowDiagramNameSheet(
                title: "Rename Flow Diagram",
                confirmLabel: "Save",
                initialName: diagram.name
            ) { newName in
                diagram.name = newName
                diagram.updatedAt = .now
            }
        }
    }
}
