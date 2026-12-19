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
    @StateObject private var richTextController = RichTextController()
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
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Node Properties")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Close Inspector")
            }

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    InspectorField("Element Type") {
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

                    InspectorField("Title") {
                        TextField("e.g., Login, OTP, Validate", text: $node.title)
                            .appInputFieldStyle()
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Description")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        VStack(spacing: 0) {
                            RichTextToolbar(controller: richTextController)
                            Divider()
                            RichTextEditorView(
                                attributedText: $attributedDescription,
                                controller: richTextController
                            )
                            .frame(height: 170)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius))
                        .overlay(
                            RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                                .strokeBorder(.secondary.opacity(0.28), lineWidth: 1)
                        )
                    }

                    InspectorField("Comment") {
                        TextField("e.g., good flow", text: $node.noteText)
                            .appInputFieldStyle()
                            .focused($isNoteFocused)
                    }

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
        .padding(18)
        .frame(width: 400)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color(nsColor: .separatorColor))
                .frame(width: 1)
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
}

struct FlowEdgeInspectorPanel: View {
    @Bindable var edge: FlowEdge
    let sourceTitle: String
    let targetTitle: String
    let resolvedAutoColor: Color
    let onDelete: () -> Void
    let onClose: () -> Void

    private let quickLabels = ["if valid", "else", "yes", "no", "done"]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Connection")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Path")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        HStack(spacing: 6) {
                            Text(sourceTitle)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                            Image(systemName: "arrow.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(targetTitle)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                    }

                    InspectorField("Condition / Label") {
                        TextField("e.g., if valid, else", text: $edge.label)
                            .appInputFieldStyle()
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Quick Labels")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 8)], spacing: 8) {
                            ForEach(quickLabels, id: \.self) { suggestion in
                                Button(suggestion) {
                                    edge.label = suggestion
                                }
                                .buttonStyle(AppSecondaryButtonStyle(horizontalPadding: 10, fillWidth: true))
                            }
                        }
                    }

                    InspectorField("Line Style") {
                        AppSelectMenu(
                            selection: Binding(
                                get: { edge.lineStyle },
                                set: { edge.lineStyle = $0 }
                            ),
                            options: FlowEdgeLineStyle.allCases
                        ) { style in
                            Text(style.displayName)
                        }
                    }

                    InspectorField("Arrow Type") {
                        AppSelectMenu(
                            selection: Binding(
                                get: { edge.arrowMode },
                                set: { edge.arrowMode = $0 }
                            ),
                            options: FlowEdgeArrowMode.allCases
                        ) { mode in
                            Label(mode.displayName, systemImage: mode.shortSymbol)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Line Color")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            Button {
                                edge.edgeColor = .auto
                            } label: {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(resolvedAutoColor)
                                        .frame(width: 10, height: 10)
                                    Text("Auto")
                                        .font(.subheadline.weight(.medium))
                                }
                                .padding(.horizontal, AppControlMetrics.horizontalPadding)
                                .frame(height: AppControlMetrics.controlHeight)
                                .background(
                                    edge.edgeColor == .auto
                                        ? Color.accentColor.opacity(0.14)
                                        : Color(nsColor: .controlBackgroundColor),
                                    in: RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                                        .strokeBorder(
                                            edge.edgeColor == .auto ? Color.accentColor : Color.secondary.opacity(0.28),
                                            lineWidth: edge.edgeColor == .auto ? 1.4 : 1
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                            .help("Auto-color (green for success/valid, red for error/stop)")

                            ForEach(FlowEdgeColor.allCases.filter { $0 != .auto }) { colorOption in
                                Button {
                                    edge.edgeColor = colorOption
                                } label: {
                                    Circle()
                                        .fill(colorOption.swiftUIColor)
                                        .frame(width: 24, height: 24)
                                        .overlay {
                                            if edge.edgeColor == colorOption {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                                .help(colorOption.displayName)
                            }
                        }
                    }
                }
            }

            Divider()

            Button(role: .destructive, action: onDelete) {
                Label("Delete Connection", systemImage: "trash")
            }
            .buttonStyle(AppDestructiveButtonStyle(fillWidth: true))
        }
        .padding(18)
        .frame(width: 400)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color(nsColor: .separatorColor))
                .frame(width: 1)
        }
    }
}

struct FlowDiagramNameSheet: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let confirmLabel: String
    let initialName: String
    let onConfirm: (String) -> Void

    @State private var name: String
    @FocusState private var isFocused: Bool

    init(title: String, confirmLabel: String, initialName: String = "", onConfirm: @escaping (String) -> Void) {
        self.title = title
        self.confirmLabel = confirmLabel
        self.initialName = initialName
        self.onConfirm = onConfirm
        _name = State(initialValue: initialName)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(title)
                    .font(.headline)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            InspectorField("Diagram Name") {
                TextField("e.g., User Onboarding Flow", text: $name)
                    .appInputFieldStyle()
                    .focused($isFocused)
                    .onSubmit(submit)
            }

            Divider()

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(AppSecondaryButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button(confirmLabel, action: submit)
                    .buttonStyle(AppPrimaryButtonStyle())
                    .disabled(trimmedName.isEmpty)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 380)
        .onAppear {
            isFocused = true
        }
    }

    private func submit() {
        guard !trimmedName.isEmpty else { return }
        onConfirm(trimmedName)
        dismiss()
    }
}

private struct InspectorField<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content
        }
    }
}
