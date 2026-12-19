import SwiftUI
import SwiftData

@main
struct FirstAppApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .defaultSize(width: 1160, height: 720)
        .modelContainer(for: [
            AppUser.self,
            Project.self,
            BoardColumn.self,
            TodoItem.self,
            FlowDiagram.self,
            FlowNode.self,
            FlowEdge.self
        ])
    }
}
