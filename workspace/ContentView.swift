import SwiftUI
import SwiftData

private enum ProjectScreen {
    case hub
    case progressReport
    case flowDiagram
}

struct ContentView: View {
    @Query(sort: \AppUser.createdAt) private var users: [AppUser]
    @Query(sort: \Project.createdAt, order: .reverse) private var projects: [Project]

    @AppStorage("authenticatedUserEmail") private var authenticatedUserEmail = ""
    @State private var selectedProject: Project?
    @State private var projectScreen: ProjectScreen = .hub

    private var currentUser: AppUser? {
        guard !authenticatedUserEmail.isEmpty else { return nil }
        return users.first { $0.email == authenticatedUserEmail }
    }

    var body: some View {
        Group {
            if let currentUser {
                if let selectedProject {
                    switch projectScreen {
                    case .hub:
                        ProjectDetailHubView(
                            project: selectedProject,
                            currentUser: currentUser,
                            users: users,
                            onBackToProjects: {
                                withAnimation(.snappy(duration: 0.22)) {
                                    self.selectedProject = nil
                                    self.projectScreen = .hub
                                }
                            },
                            onOpenProgressReport: {
                                withAnimation(.snappy(duration: 0.22)) {
                                    self.projectScreen = .progressReport
                                }
                            },
                            onOpenFlowDiagram: {
                                withAnimation(.snappy(duration: 0.22)) {
                                    self.projectScreen = .flowDiagram
                                }
                            },
                            onSignOut: signOut
                        )

                    case .progressReport:
                        ProjectBoardView(project: selectedProject) {
                            withAnimation(.snappy(duration: 0.22)) {
                                self.projectScreen = .hub
                            }
                        }

                    case .flowDiagram:
                        FlowDiagramView(project: selectedProject) {
                            withAnimation(.snappy(duration: 0.22)) {
                                self.projectScreen = .hub
                            }
                        }
                    }
                } else {
                    ProjectsHomeView(
                        currentUser: currentUser,
                        users: users,
                        projects: projects,
                        onSelectProject: { project in
                            withAnimation(.snappy(duration: 0.22)) {
                                self.selectedProject = project
                                self.projectScreen = .hub
                            }
                        },
                        onSignOut: signOut
                    )
                }
            } else {
                AuthView(users: users) { user in
                    withAnimation(.snappy(duration: 0.25)) {
                        authenticatedUserEmail = user.email
                    }
                }
            }
        }
        .frame(minWidth: 880, minHeight: 540)
    }

    private func signOut() {
        withAnimation(.snappy(duration: 0.22)) {
            selectedProject = nil
            projectScreen = .hub
            authenticatedUserEmail = ""
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(
            for: [
                AppUser.self,
                Project.self,
                BoardColumn.self,
                TodoItem.self,
                FlowDiagram.self,
                FlowNode.self,
                FlowEdge.self
            ],
            inMemory: true
        )
}
