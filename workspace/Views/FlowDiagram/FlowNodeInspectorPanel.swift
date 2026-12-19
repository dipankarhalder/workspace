import AppKit
import SwiftUI

struct FlowNodeInspectorPanel: View {
    @Bindable var node: FlowNode
    let allNodes: [FlowNode]
    let outgoingEdges: [FlowEdge]
    let focusNoteOnAppear: Bool
    let onSelectEdge: (FlowEdge) -> Void
    let onDeleteEdge: (FlowEdge) -> Void
    let onStartConnect: () -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void
    let onClose: () -> Void

    @State private var attributedDescription: NSAttributedString
    @FocusState private var isNoteFocused: Bool

    init(
        node: FlowNode,
        allNodes: [FlowNode],
        outgoingEdges: [FlowEdge],
        focusNoteOnAppear: Bool,
        onSelectEdge: @escaping (FlowEdge) -> Void,
        onDeleteEdge: @escaping (FlowEdge) -> Void,
        onStartConnect: @escaping () -> Void,
        onDuplicate: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.node = node
        self.allNodes = allNodes
        self.outgoingEdges = outgoingEdges
        self.focusNoteOnAppear = focusNoteOnAppear
        self.onSelectEdge = onSelectEdge
        self.onDeleteEdge = onDeleteEdge
        self.onStartConnect = onStartConnect
        self.onDuplicate = onDuplicate
        self.onDelete = onDelete
        self.onClose = onClose
        _attributedDescription = State(initialValue: node.attributedDescription)
    }

    private var nodesById: [UUID: FlowNode] {
        Dictionary(uniqueKeysWithValues: allNodes.map { ($0.id, $0) })
    }

    var body: some View {
        AppSideDrawer(title: "Node Properties", closeHelp: "Close Inspector", onClose: onClose) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    AppFormField("Element Type") {
                        AppSelectMenu(
                            selection: Binding(
                                get: { node.kind },
                                set: { newKind in
                                    let oldDefaultTitle = node.kind.defaultTitle
                                    let oldDefaultName = node.kind.displayName
                                    node.kind = newKind
                                    if node.title.isEmpty || node.title == oldDefaultTitle || node.title == oldDefaultName {
                                        node.title = newKind.defaultTitle
                                    }
                                }
                            ),
                            options: FlowNodeKind.allCases
                        ) { kind in
                            Label(kind.displayName, systemImage: kind.systemImage)
                        }
                    }

                    AppFormField("Title") {
                        TextField("e.g., Login, OTP, Validate", text: $node.title)
                            .appInputFieldStyle()
                    }

                    AppFormField("Description", spacing: 6) {
                        AppRichTextEditorBox(attributedText: $attributedDescription, fixedHeight: 170)
                    }

                    AppFormField("Comment") {
                        TextField("e.g., good flow", text: $node.noteText)
                            .appInputFieldStyle()
                            .focused($isNoteFocused)
                    }

                    outgoingConnectionsSection
                }
            }

            Divider()

            HStack(spacing: 10) {
                Button(action: onDuplicate) {
                    Label("Duplicate", systemImage: "plus.square.on.square")
                }
                .buttonStyle(AppSecondaryButtonStyle())

                Spacer()

                Button(role: .destructive, action: onDelete) {
                    Label("Delete", systemImage: "trash")
                }
                .buttonStyle(AppDestructiveButtonStyle())
            }
        }
        .onChange(of: attributedDescription) { _, newValue in
            node.attributedDescription = newValue
        }
        .onAppear {
            if focusNoteOnAppear {
                isNoteFocused = true
            }
        }
        .onChange(of: focusNoteOnAppear) { _, shouldFocus in
            if shouldFocus {
                isNoteFocused = true
            }
        }
    }

    private var outgoingConnectionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Outgoing Connections")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Button(action: onStartConnect) {
                    Label("Connect", systemImage: "plus")
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }

            if outgoingEdges.isEmpty {
                Text("No outgoing connections yet.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 6) {
                    ForEach(outgoingEdges) { edge in
                        let targetTitle = nodesById[edge.targetNodeId]?.title ?? "Target"
                        HStack(spacing: 8) {
                            Button {
                                onSelectEdge(edge)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.right")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Text(targetTitle)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    if !edge.label.isEmpty {
                                        Text(edge.label)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.secondary.opacity(0.12), in: Capsule())
                                    }
                                    Spacer()
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button(role: .destructive) {
                                onDeleteEdge(edge)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(.red.opacity(0.85))
                            }
                            .buttonStyle(.plain)
                            .help("Remove connection")
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(.secondary.opacity(0.18), lineWidth: 1)
                        )
                    }
                }
            }
        }
    }
}
