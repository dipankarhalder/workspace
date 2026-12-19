import SwiftUI

struct FlowEdgeInspectorPanel: View {
    @Bindable var edge: FlowEdge
    let sourceTitle: String
    let targetTitle: String
    let resolvedAutoColor: Color
    let onDelete: () -> Void
    let onClose: () -> Void

    private let quickLabels = ["if valid", "else", "yes", "no", "done"]

    var body: some View {
        AppSideDrawer(title: "Connection", onClose: onClose) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    AppFormField("Path", spacing: 6) {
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

                    AppFormField("Condition / Label") {
                        TextField("e.g., if valid, else", text: $edge.label)
                            .appInputFieldStyle()
                    }

                    AppFormField("Quick Labels", spacing: 6) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 8)], spacing: 8) {
                            ForEach(quickLabels, id: \.self) { suggestion in
                                Button(suggestion) {
                                    edge.label = suggestion
                                }
                                .buttonStyle(AppSecondaryButtonStyle(horizontalPadding: 10, fillWidth: true))
                            }
                        }
                    }

                    AppFormField("Line Style") {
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

                    AppFormField("Arrow Type") {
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

                    lineColorPicker
                }
            }

            Divider()

            Button(role: .destructive, action: onDelete) {
                Label("Delete Connection", systemImage: "trash")
            }
            .buttonStyle(AppDestructiveButtonStyle(fillWidth: true))
        }
    }

    private var lineColorPicker: some View {
        AppFormField("Line Color", spacing: 8) {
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
