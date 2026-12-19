import SwiftUI

struct FlowDiagramHeaderBar: View {
    let projectName: String
    let nodeCount: Int
    let edgeCount: Int
    let diagrams: [FlowDiagram]
    let activeDiagram: FlowDiagram?
    let zoomScale: CGFloat
    let onBack: () -> Void
    let onSelectDiagram: (FlowDiagram) -> Void
    let onCreateDiagram: () -> Void
    let onRenameDiagram: (FlowDiagram) -> Void
    let onDeleteDiagram: (FlowDiagram) -> Void
    let onAdjustZoom: (CGFloat) -> Void
    let onResetViewport: () -> Void

    @State private var isShowingDiagramSwitcher = false

    var body: some View {
        AppTopBar {
            AppLogoView(size: 26)

            Button(action: onBack) {
                Label(projectName, systemImage: "chevron.left")
            }
            .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight))

            Divider()
                .frame(height: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text("Flow Diagram")
                    .font(.system(size: 18, weight: .bold, design: .rounded))

                Text("\(nodeCount) nodes • \(edgeCount) connections")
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
                    diagramSwitcherPopover(current: current)
                }
            }

            Spacer()

            HStack(spacing: 6) {
                Button {
                    onAdjustZoom(-0.15)
                } label: {
                    Image(systemName: "minus")
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight, horizontalPadding: 10))
                .help("Zoom out")

                Button("\(Int(round(zoomScale * 100)))%") {
                    onResetViewport()
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight, horizontalPadding: 12))
                .help("Reset zoom and pan")

                Button {
                    onAdjustZoom(0.15)
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight, horizontalPadding: 10))
                .help("Zoom in")
            }
        }
    }

    private func diagramSwitcherPopover(current: FlowDiagram) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(diagrams) { diagram in
                AppPopoverOptionRow(isSelected: diagram.id == current.id, minWidth: 190) {
                    isShowingDiagramSwitcher = false
                    onSelectDiagram(diagram)
                } label: {
                    Text(diagram.name)
                }
            }

            Divider()
                .padding(.vertical, 4)

            Button {
                isShowingDiagramSwitcher = false
                onCreateDiagram()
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
                onRenameDiagram(current)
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
                    onDeleteDiagram(current)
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
