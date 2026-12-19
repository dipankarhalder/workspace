import Foundation
import SwiftUI

enum FlowNodeKind: String, CaseIterable, Identifiable {
    case start
    case action
    case decision
    case data
    case subprocess
    case end
    case indicator

    var id: Self { self }

    var displayName: String {
        switch self {
        case .start: return "Start"
        case .action: return "Action"
        case .decision: return "Decision"
        case .data: return "Input / Data"
        case .subprocess: return "Subprocess"
        case .end: return "End"
        case .indicator: return "Indicator"
        }
    }

    var defaultTitle: String {
        switch self {
        case .start: return "Start"
        case .action: return "Action"
        case .decision: return "Decision"
        case .data: return "Input / Data"
        case .subprocess: return "Subprocess"
        case .end: return "Stop and notify"
        case .indicator: return "Status indicator"
        }
    }

    var defaultTags: String {
        switch self {
        case .decision: return "status, valid"
        case .data: return "name, email, type"
        default: return ""
        }
    }

    /// Clean line SF Symbol without enclosing circle backgrounds.
    var systemImage: String {
        switch self {
        case .start: return "bolt"
        case .action: return "wrench.and.screwdriver"
        case .decision: return "arrow.triangle.branch"
        case .data: return "doc.text"
        case .subprocess: return "sparkles"
        case .end: return "stop"
        case .indicator: return "arrow.triangle.2.circlepath"
        }
    }

    /// Compact capsule pill style (End / Indicator) vs full card style.
    var isPillStyle: Bool {
        self == .end || self == .indicator
    }

    var defaultSize: CGSize {
        isPillStyle ? CGSize(width: 170, height: 54) : CGSize(width: 220, height: 96)
    }

    var accentColor: Color {
        switch self {
        case .start: return Color(red: 0.43, green: 0.25, blue: 0.78)
        case .action: return Color(red: 0.22, green: 0.26, blue: 0.34)
        case .decision: return Color(red: 0.84, green: 0.47, blue: 0.14)
        case .data: return Color(red: 0.08, green: 0.52, blue: 0.62)
        case .subprocess: return Color(red: 0.76, green: 0.26, blue: 0.55)
        case .end: return Color(red: 0.84, green: 0.22, blue: 0.38)
        case .indicator: return Color(red: 0.09, green: 0.62, blue: 0.42)
        }
    }

    func headerBackground(for colorScheme: ColorScheme) -> Color {
        accentColor.opacity(colorScheme == .dark ? 0.22 : 0.11)
    }
}

enum FlowEdgeLineStyle: String, CaseIterable, Identifiable {
    case solid
    case dashed

    var id: Self { self }

    var displayName: String {
        switch self {
        case .solid: return "Solid Line"
        case .dashed: return "Dashed Line"
        }
    }
}

enum FlowEdgeArrowMode: String, CaseIterable, Identifiable {
    case single
    case both
    case none

    var id: Self { self }

    var displayName: String {
        switch self {
        case .single: return "Single Arrow (→)"
        case .both: return "Both Sides (↔)"
        case .none: return "No Arrow (—)"
        }
    }

    var shortSymbol: String {
        switch self {
        case .single: return "arrow.right"
        case .both: return "arrow.left.and.right"
        case .none: return "minus"
        }
    }
}

enum FlowEdgeColor: String, CaseIterable, Identifiable {
    case auto
    case neutral
    case green
    case red
    case amber
    case blue
    case purple

    var id: Self { self }

    var displayName: String {
        switch self {
        case .auto: return "Auto"
        case .neutral: return "Gray"
        case .green: return "Green"
        case .red: return "Red"
        case .amber: return "Amber"
        case .blue: return "Blue"
        case .purple: return "Purple"
        }
    }

    var swiftUIColor: Color {
        switch self {
        case .auto: return Color.secondary.opacity(0.65)
        case .neutral: return Color.secondary.opacity(0.65)
        case .green: return Color(red: 0.12, green: 0.62, blue: 0.36)
        case .red: return Color(red: 0.84, green: 0.22, blue: 0.30)
        case .amber: return Color(red: 0.86, green: 0.50, blue: 0.12)
        case .blue: return Color(red: 0.04, green: 0.42, blue: 0.82)
        case .purple: return Color(red: 0.46, green: 0.26, blue: 0.80)
        }
    }
}
