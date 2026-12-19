import SwiftUI

struct BoardHeaderView: View {
    let projectName: String
    let completedCount: Int
    let totalCount: Int
    let onBack: () -> Void
    let onAddTap: () -> Void

    private var progress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }

    var body: some View {
        HStack(spacing: 12) {
            AppLogoView(size: 26)

            Button(action: onBack) {
                Label(projectName, systemImage: "chevron.left")
            }
            .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight))

            Divider()
                .frame(height: 22)

            VStack(alignment: .leading, spacing: 3) {
                Text("Progress Report")
                    .font(.system(size: 18, weight: .bold, design: .rounded))

                HStack(spacing: 8) {
                    Text("\(completedCount)/\(totalCount) Done")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                        .frame(width: 90)
                        .tint(.green)
                }
            }

            Spacer()

            Button(action: onAddTap) {
                Label("Create", systemImage: "plus")
            }
            .buttonStyle(AppPrimaryButtonStyle(height: AppControlMetrics.headerHeight))
            .keyboardShortcut("n", modifiers: .command)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }
}

#Preview {
    BoardHeaderView(
        projectName: "Mobile Web",
        completedCount: 1,
        totalCount: 2,
        onBack: {},
        onAddTap: {}
    )
}
