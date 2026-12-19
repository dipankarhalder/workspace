import SwiftUI
import SwiftData

private enum FlowToolMode {
    case move
    case connect
}

private enum FlowWorkspaceMode: String, CaseIterable {
    case builder = "Builder"
    case preview = "Preview"
}

private enum FlowToolboxPlacement {
    case left
    case bottom
}

private enum DiagramSheetTarget: Identifiable {
    case create
    case rename(FlowDiagram)

    var id: String {
        switch self {
        case .create: return "create-diagram"
        case .rename(let diagram): return "rename-\(diagram.id.uuidString)"
        }
    }
}

struct FlowDiagramView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    let project: Project
    let onBack: () -> Void

    @State private var activeDiagram: FlowDiagram?
    @State private var toolMode: FlowToolMode = .move
    @State private var workspaceMode: FlowWorkspaceMode = .builder
    @State private var selectedNodeId: UUID?
    @State private var selectedEdgeId: UUID?
    @State private var editingEdgeId: UUID?
    @State private var connectSourceNodeId: UUID?
    @State private var connectionDraft: ConnectionDraft?
    @State private var connectionDropTargetNodeId: UUID?
    @State private var focusNoteInInspector = false
    @State private var isToolboxVisible = true
    @State private var toolboxPlacement: FlowToolboxPlacement = .left
    @State private var sidebarShowsText = true
    @State private var sidebarCustomPosition: CGPoint?
    @State private var sidebarDragStart: CGPoint?
    @State private var isShowingDiagramSwitcher = false
    @State private var diagramSheetTarget: DiagramSheetTarget?
    @State private var diagramPendingDeletion: FlowDiagram?

    @State private var nodeSizes: [UUID: CGSize] = [:]
    @State private var dragStartPositions: [UUID: CGPoint] = [:]
    @State private var panGestureStart: CGSize?
    @State private var panOffset: CGSize = .zero
    @State private var zoomScale: CGFloat = 1.0

    // Interactive Preview trace state
    @State private var previewVisitedNodeIds: [UUID] = []
    @State private var previewActiveEdgeIds: Set<UUID> = []

    private var diagrams: [FlowDiagram] {
        project.flowDiagrams.sorted { $0.createdAt < $1.createdAt }
    }

    private var nodes: [FlowNode] {
        (activeDiagram?.nodes ?? []).sorted { $0.createdAt < $1.createdAt }
    }

    private var edges: [FlowEdge] {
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
            headerBar

            HStack(spacing: 0) {
                ZStack {
                    dottedCanvasBackground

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

                    // Top Status / Mode Banner
                    VStack {
                        if workspaceMode == .builder && toolMode == .connect {
                            connectModeBanner
                                .padding(.top, 14)
                        } else if workspaceMode == .preview {
                            previewStepperBanner
                                .padding(.top, 14)
                        }
                        Spacer()
                    }

                    // Floating Left Node Toolbox (draggable anywhere, toggleable labels)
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

                            floatingLeftToolbox(
                                sidebarWidth: sidebarWidth,
                                currentPosition: CGPoint(x: clampedX, y: clampedY)
                            )
                            .position(x: clampedX, y: clampedY)
                        }
                    }

                    // Floating Bottom Pill Toolbar (+ docked Toolbox when moved to bottom)
                    VStack {
                        Spacer()
                        HStack(spacing: 10) {
                            if workspaceMode == .builder && isToolboxVisible && toolboxPlacement == .bottom {
                                floatingBottomToolbox
                            }
                            floatingBottomToolbar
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
                            onDeleteEdge: { edge in
                                deleteEdge(edge)
                            },
                            onStartConnect: {
                                toolMode = .connect
                                connectSourceNodeId = node.id
                            },
                            onDuplicate: {
                                duplicateNode(node)
                            },
                            onDelete: {
                                deleteNode(node)
                            },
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
                            onDelete: {
                                deleteEdge(edge)
                            },
                            onClose: {
                                selectedEdgeId = nil
                            }
                        )
                    }
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            loadInitialDiagram()
        }
        .sheet(item: $diagramSheetTarget) { target in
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

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 12) {
            AppLogoView(size: 26)

            Button(action: onBack) {
                Label(project.name, systemImage: "chevron.left")
            }
            .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight))

            Divider()
                .frame(height: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text("Flow Diagram")
                    .font(.system(size: 18, weight: .bold, design: .rounded))

                Text("\(nodes.count) nodes • \(edges.count) connections")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let current = activeDiagram {
                Button {
                    isShowingDiagramSwitcher.toggle()
                } label: {
                    HStack(spacing: 8) {
                        Text(current.name)
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(AppSecondaryButtonStyle(horizontalPadding: AppControlMetrics.horizontalPadding))
                .popover(isPresented: $isShowingDiagramSwitcher, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(diagrams) { diagram in
                            Button {
                                isShowingDiagramSwitcher = false
                                selectDiagram(diagram)
                            } label: {
                                HStack(spacing: 8) {
                                    Text(diagram.name)
                                        .font(.subheadline.weight(diagram.id == current.id ? .semibold : .regular))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Spacer(minLength: 12)
                                    if diagram.id == current.id {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(Color.accentColor)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .frame(minWidth: 190, minHeight: 32, alignment: .leading)
                                .background(
                                    diagram.id == current.id ? Color.accentColor.opacity(0.10) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 6)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 6))
                            }
                            .buttonStyle(.plain)
                        }

                        Divider()
                            .padding(.vertical, 4)

                        Button {
                            isShowingDiagramSwitcher = false
                            diagramSheetTarget = .create
                        } label: {
                            Label("New Flow", systemImage: "plus")
                                .font(.subheadline)
                                .padding(.horizontal, 10)
                                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            isShowingDiagramSwitcher = false
                            diagramSheetTarget = .rename(current)
                        } label: {
                            Label("Rename", systemImage: "pencil")
                                .font(.subheadline)
                                .padding(.horizontal, 10)
                                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if diagrams.count > 1 {
                            Button(role: .destructive) {
                                isShowingDiagramSwitcher = false
                                diagramPendingDeletion = current
                            } label: {
                                Label("Delete", systemImage: "trash")
                                    .font(.subheadline)
                                    .foregroundStyle(.red)
                                    .padding(.horizontal, 10)
                                    .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(6)
                }
            }

            Spacer()

            HStack(spacing: 6) {
                Button {
                    adjustZoom(by: -0.15)
                } label: {
                    Image(systemName: "minus")
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight, horizontalPadding: 10))
                .help("Zoom out")

                Button("\(Int(round(zoomScale * 100)))%") {
                    resetViewport()
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight, horizontalPadding: 12))
                .help("Reset zoom and pan")

                Button {
                    adjustZoom(by: 0.15)
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight, horizontalPadding: 10))
                .help("Zoom in")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    // MARK: - Canvas Background

    private var dottedCanvasBackground: some View {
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

    // MARK: - Floating Node Toolbox

    private func floatingLeftToolbox(sidebarWidth: CGFloat, currentPosition: CGPoint) -> some View {
        let dragHandleGesture = DragGesture(coordinateSpace: .named("flowCanvasArea"))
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

        return VStack(alignment: sidebarShowsText ? .leading : .center, spacing: 4) {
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
                    ToolboxNodeButton(
                        kind: kind,
                        showsLabel: true,
                        tooltipEdge: .trailing
                    ) {
                        addNodeAtViewportCenter(kind: kind)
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
                    ToolboxNodeButton(
                        kind: kind,
                        showsLabel: false,
                        tooltipEdge: .trailing
                    ) {
                        addNodeAtViewportCenter(kind: kind)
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

    private var floatingBottomToolbox: some View {
        HStack(spacing: 4) {
            ForEach(FlowNodeKind.allCases) { kind in
                ToolboxNodeButton(kind: kind, showsLabel: false, tooltipEdge: .top) {
                    addNodeAtViewportCenter(kind: kind)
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

    // MARK: - Floating Bottom Pill Toolbar

    private var floatingBottomToolbar: some View {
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

            Button {
                workspaceMode = .builder
                if selectedNode != nil {
                    focusNoteInInspector = true
                } else if let first = nodes.first {
                    selectedNodeId = first.id
                    focusNoteInInspector = true
                }
            } label: {
                Image(systemName: "bubble.left")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.primary)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Add or edit note on selected node")

            Button {
                workspaceMode = .builder
                withAnimation(.snappy(duration: 0.18)) {
                    isToolboxVisible.toggle()
                }
            } label: {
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
                        switchWorkspaceMode(to: mode)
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

    // MARK: - Banners

    private var connectModeBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "point.3.connected.trianglepath.dotted")
                .foregroundStyle(Color(red: 0.43, green: 0.25, blue: 0.78))

            Text(connectSourceNodeId == nil
                 ? "Connect mode: click the source node."
                 : "Now click the target node to connect.")
                .font(.subheadline.weight(.medium))

            Button("Cancel") {
                toolMode = .move
                connectSourceNodeId = nil
            }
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

    private var previewStepperBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "play.circle")
                .foregroundStyle(FlowNodeKind.indicator.accentColor)

            if let current = previewCurrentNode {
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
                            stepPreview(along: edge)
                        }
                        .buttonStyle(AppSecondaryButtonStyle(height: 30, horizontalPadding: 10))
                    }
                }

                Button("Restart") {
                    startPreviewFromBeginning()
                }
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

    // MARK: - Gestures

    private func nodeDragGesture(for node: FlowNode) -> some Gesture {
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

    private var canvasPanGesture: some Gesture {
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

    private func loadInitialDiagram() {
        let diagram = FlowDiagramSeeder.ensureDefaultDiagramIfNeeded(for: project, in: modelContext)
        selectDiagram(diagram)
    }

    private func selectDiagram(_ diagram: FlowDiagram) {
        activeDiagram = diagram
        selectedNodeId = nil
        selectedEdgeId = nil
        connectSourceNodeId = nil
        zoomScale = CGFloat(min(max(diagram.zoomScale, 0.4), 2.0))
        panOffset = CGSize(width: diagram.panOffsetX, height: diagram.panOffsetY)
        previewVisitedNodeIds = []
        previewActiveEdgeIds = []
    }

    private func deleteDiagram(_ diagram: FlowDiagram) {
        let remaining = diagrams.filter { $0.id != diagram.id }
        modelContext.delete(diagram)
        if let next = remaining.first {
            selectDiagram(next)
        } else {
            let fresh = FlowDiagramSeeder.ensureDefaultDiagramIfNeeded(for: project, in: modelContext)
            selectDiagram(fresh)
        }
    }

    private func handleNodeTap(_ node: FlowNode) {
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

    private func hitTestNode(at canvasPoint: CGPoint, excluding sourceId: UUID) -> FlowNode? {
        for candidate in nodes where candidate.id != sourceId {
            let fallbackBase = candidate.kind.isPillStyle ? CGSize(width: 170, height: 54) : CGSize(width: 220, height: 96)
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

    private func createEdge(from sourceId: UUID, to targetId: UUID, label: String = "") {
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

    private func addNodeAtViewportCenter(kind: FlowNodeKind) {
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

    private func quickAddNode(from source: FlowNode, kind: FlowNodeKind, direction: QuickAddDirection) {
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

    private func duplicateNode(_ node: FlowNode) {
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

    private func deleteNode(_ node: FlowNode) {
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

    private func deleteEdge(_ edge: FlowEdge) {
        if selectedEdgeId == edge.id {
            selectedEdgeId = nil
        }
        if editingEdgeId == edge.id {
            editingEdgeId = nil
        }
        modelContext.delete(edge)
        activeDiagram?.updatedAt = .now
    }

    private func switchWorkspaceMode(to mode: FlowWorkspaceMode) {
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

    private func startPreviewFromBeginning() {
        let entry = nodes.first(where: { $0.kind == .start }) ?? nodes.first
        if let entry {
            previewVisitedNodeIds = [entry.id]
        } else {
            previewVisitedNodeIds = []
        }
        previewActiveEdgeIds = []
    }

    private func stepPreview(along edge: FlowEdge) {
        previewActiveEdgeIds.insert(edge.id)
        previewVisitedNodeIds.append(edge.targetNodeId)
    }

    private func adjustZoom(by delta: CGFloat) {
        zoomScale = min(max(zoomScale + delta, 0.4), 2.0)
        saveViewportState()
    }

    private func resetViewport() {
        withAnimation(.snappy(duration: 0.2)) {
            zoomScale = 1.0
            panOffset = .zero
        }
        saveViewportState()
    }

    private func saveViewportState() {
        activeDiagram?.zoomScale = Double(zoomScale)
        activeDiagram?.panOffsetX = Double(panOffset.width)
        activeDiagram?.panOffsetY = Double(panOffset.height)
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
                HStack(spacing: 8) {
                    Image(systemName: kind.systemImage)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(kind.accentColor)
                        .frame(width: 18, height: 18)

                    Text(kind.displayName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
                .frame(height: 32)
                .background(
                    isHovered ? Color.secondary.opacity(0.10) : Color.clear,
                    in: RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                )
                .contentShape(RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius))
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
