import Foundation
import SwiftData
import SwiftUI

enum ProjectTheme: String, CaseIterable, Identifiable {
    case blue = "Blue"
    case indigo = "Indigo"
    case teal = "Teal"
    case orange = "Orange"
    case purple = "Purple"

    var id: Self { self }

    var color: Color {
        switch self {
        case .blue: return Color(red: 0.04, green: 0.35, blue: 0.80)
        case .indigo: return .indigo
        case .teal: return .teal
        case .orange: return .orange
        case .purple: return .purple
        }
    }
}

@Model
final class Project {
    var name: String
    var summary: String
    var themeRaw: String
    var createdByEmail: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \BoardColumn.project)
    var columns: [BoardColumn] = []

    @Relationship(deleteRule: .cascade, inverse: \TodoItem.project)
    var tasks: [TodoItem] = []

    @Relationship(deleteRule: .cascade, inverse: \FlowDiagram.project)
    var flowDiagrams: [FlowDiagram] = []

    var theme: ProjectTheme {
        get { ProjectTheme(rawValue: themeRaw) ?? .blue }
        set { themeRaw = newValue.rawValue }
    }

    var doneColumnNames: Set<String> {
        Set(columns.filter(\.isDoneColumn).map(\.name))
    }

    var completedTaskCount: Int {
        let doneNames = doneColumnNames
        return tasks.filter { doneNames.contains($0.statusName) || $0.isDone }.count
    }

    init(
        name: String,
        summary: String = "",
        theme: ProjectTheme = .blue,
        createdByEmail: String = "",
        createdAt: Date = .now
    ) {
        self.name = name
        self.summary = summary
        self.themeRaw = theme.rawValue
        self.createdByEmail = createdByEmail
        self.createdAt = createdAt
    }
}
