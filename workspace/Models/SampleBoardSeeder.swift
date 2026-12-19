import Foundation
import SwiftData

enum SampleBoardSeeder {
    static func seedDefaultColumnsIfNeeded(for project: Project, in context: ModelContext) {
        guard project.columns.isEmpty else { return }

        let defaults: [(String, Int, Bool)] = [
            ("TO DO", 0, false),
            ("IN PROGRESS", 1, false),
            ("IN REVIEW", 2, false),
            ("DONE", 3, true)
        ]

        for (name, order, isDone) in defaults {
            let column = BoardColumn(
                name: name,
                sortOrder: order,
                isDoneColumn: isDone,
                project: project
            )
            context.insert(column)
        }
    }
}
