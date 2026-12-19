import SwiftUI

enum TaskPriority: Int, CaseIterable, Identifiable {
    case low = 0
    case medium = 1
    case high = 2
    case urgent = 3

    var id: Self { self }

    var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        case .urgent: return "Urgent"
        }
    }

    var color: Color {
        switch self {
        case .low: return Color(red: 0.16, green: 0.48, blue: 0.88)
        case .medium: return Color(red: 0.92, green: 0.55, blue: 0.12)
        case .high: return Color(red: 0.88, green: 0.31, blue: 0.25)
        case .urgent: return Color(red: 0.82, green: 0.16, blue: 0.16)
        }
    }
}
