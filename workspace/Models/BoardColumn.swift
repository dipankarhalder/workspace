import Foundation
import SwiftData

@Model
final class BoardColumn {
    var name: String
    var sortOrder: Int
    var isDoneColumn: Bool
    var createdAt: Date
    var project: Project?

    var dragIdentifier: String {
        String(UInt(bitPattern: ObjectIdentifier(self)))
    }

    init(
        name: String,
        sortOrder: Int,
        isDoneColumn: Bool = false,
        project: Project? = nil,
        createdAt: Date = .now
    ) {
        self.name = name
        self.sortOrder = sortOrder
        self.isDoneColumn = isDoneColumn
        self.project = project
        self.createdAt = createdAt
    }
}
