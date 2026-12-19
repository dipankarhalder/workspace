import SwiftUI
import SwiftData

struct ProjectDetailHubView: View {
    @Environment(\.modelContext) private var modelContext

    let project: Project
    let currentUser: AppUser
    let users: [AppUser]
    let onBackToProjects: () -> Void
    let onOpenProgressReport: () -> Void
    let onOpenFlowDiagram: () -> Void
    let onSignOut: () -> Void

    @State private var isShowingEditProject = false
    @State private var isShowingTeamSheet = false

    private var doneColumnNames: Set<String> {
        Set(project.columns.filter(\.isDoneColumn).map(\.name))
    }

    private var completedCount: Int {
        project.tasks.filter { doneColumnNames.contains($0.statusName) || $0.isDone }.count
    }

    private var flowBadgeText: String {
        let count = project.flowDiagrams.count
        if count == 0 {
            return "Flow"
        }
        let totalNodes = project.flowDiagrams.reduce(0) { $0 + $1.nodes.count }
        return count == 1 ? "\(totalNodes) Nodes" : "\(count) Flows"
    }

    private var linkGridColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 250, maximum: 340), spacing: 16)]
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Navigation Bar
            HStack(spacing: 12) {
                AppLogoView(size: 26)

                Button(action: onBackToProjects) {
                    Label("Projects", systemImage: "chevron.left")
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight))

                RoundedRectangle(cornerRadius: 5)
                    .fill(project.theme.color)
                    .frame(width: 22, height: 22)
                    .overlay {
                        Text(String(project.name.prefix(1)).uppercased())
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    }

                VStack(alignment: .leading, spacing: 1) {
                    Text(project.name)
                        .font(.headline)
                    if !project.summary.isEmpty {
                        Text(project.summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Text("\(currentUser.fullName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button("Sign Out", action: onSignOut)
                    .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.bar)
            .overlay(alignment: .bottom) {
                Divider()
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Project Workspace")
                            .font(.title2.bold())
                        Text("Choose a section below to manage and track \(project.name).")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    LazyVGrid(columns: linkGridColumns, spacing: 16) {
                        HubLinkCard(
                            title: "Progress Report",
                            subtitle: "Open the Kanban task board, manage columns, and track progress (\(completedCount)/\(project.tasks.count) done).",
                            systemImage: "rectangle.split.3x1",
                            accentColor: project.theme.color,
                            badgeText: "Board",
                            action: onOpenProgressReport
                        )

                        HubLinkCard(
                            title: "Flow Diagram",
                            subtitle: "Design visual workflows with start, action, decision, indicator, and end nodes.",
                            systemImage: "point.3.connected.trianglepath.dotted",
                            accentColor: .teal,
                            badgeText: flowBadgeText,
                            action: onOpenFlowDiagram
                        )

                        HubLinkCard(
                            title: "Team & Access",
                            subtitle: currentUser.role == .superAdmin
                                ? "Manage internal user accounts and permissions."
                                : "View internal team members in this workspace.",
                            systemImage: "person.2",
                            accentColor: .indigo,
                            badgeText: "\(users.count) Users"
                        ) {
                            isShowingTeamSheet = true
                        }

                        HubLinkCard(
                            title: "Project Settings",
                            subtitle: "Update project name, description, color theme, or delete this project.",
                            systemImage: "gearshape",
                            accentColor: .orange,
                            badgeText: "Settings"
                        ) {
                            isShowingEditProject = true
                        }
                    }
                }
                .padding(24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $isShowingEditProject) {
            ProjectEditorSheet(existingProject: project) { name, summary, theme in
                project.name = name
                project.summary = summary
                project.theme = theme
            } onDelete: {
                modelContext.delete(project)
                onBackToProjects()
            }
        }
        .sheet(isPresented: $isShowingTeamSheet) {
            TeamManagementSheet(users: users, currentUser: currentUser)
        }
    }
}

private struct HubLinkCard: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let accentColor: Color
    let badgeText: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: systemImage)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(accentColor)
                        .frame(width: 38, height: 38)
                        .background(accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))

                    Spacer()

                    Text(badgeText)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accentColor.opacity(0.12), in: Capsule())
                        .foregroundStyle(accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)

                HStack {
                    Text("Open")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accentColor)
                    Image(systemName: "arrow.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(accentColor)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 165, alignment: .topLeading)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        isHovered ? accentColor.opacity(0.65) : Color.secondary.opacity(0.18),
                        lineWidth: isHovered ? 1.4 : 0.9
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
    }
}
