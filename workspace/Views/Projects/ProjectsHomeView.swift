import SwiftUI
import SwiftData

struct ProjectsHomeView: View {
    @Environment(\.modelContext) private var modelContext

    let currentUser: AppUser
    let users: [AppUser]
    let projects: [Project]
    let onSelectProject: (Project) -> Void
    let onSignOut: () -> Void

    @State private var isShowingCreateProject = false
    @State private var isShowingTeamSheet = false
    @State private var editingProject: Project?
    @State private var projectPendingDeletion: Project?

    private var isShowingDeleteAlert: Binding<Bool> {
        Binding(
            get: { projectPendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    projectPendingDeletion = nil
                }
            }
        )
    }

    private let columnsLayout = [
        GridItem(.adaptive(minimum: 260, maximum: 340), spacing: 16)
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Top Header
            HStack(spacing: 12) {
                AppLogoView(size: 34)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Projects")
                        .font(.system(size: 20, weight: .bold, design: .rounded))

                    Text("Signed in as \(currentUser.fullName) (\(currentUser.role.rawValue))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    isShowingTeamSheet = true
                } label: {
                    Label("Team", systemImage: "person.2")
                }
                .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight))

                Button {
                    isShowingCreateProject = true
                } label: {
                    Label("New Project", systemImage: "plus")
                }
                .buttonStyle(AppPrimaryButtonStyle(height: AppControlMetrics.headerHeight))
                .keyboardShortcut("n", modifiers: .command)

                Button("Sign Out", action: onSignOut)
                    .buttonStyle(AppSecondaryButtonStyle(height: AppControlMetrics.headerHeight))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.bar)
            .overlay(alignment: .bottom) {
                Divider()
            }

            if projects.isEmpty {
                ContentUnavailableView {
                    Label("No Projects Yet", systemImage: "folder.badge.plus")
                } description: {
                    Text("Create your first project to open its workspace links and progress report board.")
                } actions: {
                    Button("Create Project") {
                        isShowingCreateProject = true
                    }
                    .buttonStyle(AppPrimaryButtonStyle())
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: columnsLayout, spacing: 16) {
                        ForEach(projects) { project in
                            ProjectGridCard(
                                project: project,
                                onTap: {
                                    onSelectProject(project)
                                },
                                onEdit: {
                                    editingProject = project
                                },
                                onDelete: {
                                    projectPendingDeletion = project
                                }
                            )
                        }
                    }
                    .padding(20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $isShowingCreateProject) {
            ProjectEditorSheet { name, summary, theme in
                let project = Project(
                    name: name,
                    summary: summary,
                    theme: theme,
                    createdByEmail: currentUser.email
                )
                modelContext.insert(project)
                SampleBoardSeeder.seedDefaultColumnsIfNeeded(for: project, in: modelContext)
                onSelectProject(project)
            }
        }
        .sheet(item: $editingProject) { project in
            ProjectEditorSheet(existingProject: project) { name, summary, theme in
                project.name = name
                project.summary = summary
                project.theme = theme
            } onDelete: {
                modelContext.delete(project)
            }
        }
        .sheet(isPresented: $isShowingTeamSheet) {
            TeamManagementSheet(users: users, currentUser: currentUser)
        }
        .alert(
            "Delete Project",
            isPresented: isShowingDeleteAlert,
            presenting: projectPendingDeletion
        ) { project in
            Button("Cancel", role: .cancel) {
                projectPendingDeletion = nil
            }
            Button("Delete", role: .destructive) {
                modelContext.delete(project)
                projectPendingDeletion = nil
            }
        } message: { project in
            Text("Are you sure you want to delete \"\(project.name)\"? This will also delete all columns and tasks in this project.")
        }
    }
}

private struct ProjectGridCard: View {
    let project: Project
    let onTap: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var isHovered = false

    private var doneColumnNames: Set<String> {
        Set(project.columns.filter(\.isDoneColumn).map(\.name))
    }

    private var completedCount: Int {
        project.tasks.filter { doneColumnNames.contains($0.statusName) || $0.isDone }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(project.theme.color)
                    .frame(width: 32, height: 32)
                    .overlay {
                        Text(String(project.name.prefix(1)).uppercased())
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text(project.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text("\(project.tasks.count) tasks • \(completedCount) done")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }

            if !project.summary.isEmpty {
                Text(project.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            } else {
                Text("Open project workspace & progress report")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }

            HStack(spacing: 8) {
                Text("Created \(project.createdAt.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                Spacer()

                Button(action: onEdit) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Edit Project")

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.red.opacity(0.85))
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Delete Project")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(
                    isHovered ? project.theme.color.opacity(0.6) : Color.secondary.opacity(0.18),
                    lineWidth: isHovered ? 1.4 : 0.9
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 10))
        .onTapGesture(perform: onTap)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
    }
}
