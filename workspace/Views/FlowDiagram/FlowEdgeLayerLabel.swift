import SwiftUI

extension FlowEdgeLayer {
    @ViewBuilder
    func edgeLabelView(for edge: FlowEdge, at midpoint: CGPoint, accentColor: Color) -> some View {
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
    func edgeContextMenu(for edge: FlowEdge) -> some View {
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
}
