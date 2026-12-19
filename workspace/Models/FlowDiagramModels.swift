import AppKit
import Foundation
import SwiftData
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

    /// Compact capsule pill style (End / Indicator) vs full header-tinted card style.
    var isPillStyle: Bool {
        self == .end || self == .indicator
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

@Model
final class FlowDiagram {
    var id: UUID
    var name: String
    var zoomScale: Double
    var panOffsetX: Double
    var panOffsetY: Double
    var createdAt: Date
    var updatedAt: Date

    var project: Project?

    @Relationship(deleteRule: .cascade, inverse: \FlowNode.diagram)
    var nodes: [FlowNode] = []

    @Relationship(deleteRule: .cascade, inverse: \FlowEdge.diagram)
    var edges: [FlowEdge] = []

    init(
        id: UUID = UUID(),
        name: String = "Main Flow",
        zoomScale: Double = 1.0,
        panOffsetX: Double = 0,
        panOffsetY: Double = 0,
        project: Project? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.zoomScale = zoomScale
        self.panOffsetX = panOffsetX
        self.panOffsetY = panOffsetY
        self.project = project
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@Model
final class FlowNode {
    var id: UUID
    var title: String
    var kindRaw: String
    var categoryLabel: String
    var tagsRaw: String
    var noteText: String
    var descriptionText: String?
    var richDescriptionData: Data?
    var x: Double
    var y: Double
    var createdAt: Date

    var diagram: FlowDiagram?

    var kind: FlowNodeKind {
        get { FlowNodeKind(rawValue: kindRaw) ?? .action }
        set { kindRaw = newValue.rawValue }
    }

    var attributedDescription: NSAttributedString {
        get {
            RichTextDataCodec.decode(data: richDescriptionData, fallbackPlainText: descriptionText)
        }
        set {
            let encoded = RichTextDataCodec.encode(newValue)
            descriptionText = encoded.plainText
            richDescriptionData = encoded.data
        }
    }

    var tags: [String] {
        tagsRaw
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var position: CGPoint {
        get { CGPoint(x: x, y: y) }
        set {
            x = newValue.x
            y = newValue.y
        }
    }

    init(
        id: UUID = UUID(),
        title: String,
        kind: FlowNodeKind,
        categoryLabel: String? = nil,
        tagsRaw: String? = nil,
        noteText: String = "",
        descriptionText: String = "",
        richDescriptionData: Data? = nil,
        x: Double,
        y: Double,
        diagram: FlowDiagram? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.kindRaw = kind.rawValue
        self.categoryLabel = categoryLabel ?? kind.displayName
        self.tagsRaw = tagsRaw ?? kind.defaultTags
        self.noteText = noteText
        self.descriptionText = descriptionText
        self.richDescriptionData = richDescriptionData
        self.x = x
        self.y = y
        self.diagram = diagram
        self.createdAt = createdAt
    }
}

@Model
final class FlowEdge {
    var id: UUID
    var sourceNodeId: UUID
    var targetNodeId: UUID
    var label: String
    var lineStyleRaw: String?
    var arrowModeRaw: String?
    var colorRaw: String?
    var createdAt: Date

    var diagram: FlowDiagram?

    var lineStyle: FlowEdgeLineStyle {
        get {
            if lineStyleRaw == "dottedAnimated" {
                return .dashed
            }
            return FlowEdgeLineStyle(rawValue: lineStyleRaw ?? "") ?? .solid
        }
        set { lineStyleRaw = newValue.rawValue }
    }

    var arrowMode: FlowEdgeArrowMode {
        get { FlowEdgeArrowMode(rawValue: arrowModeRaw ?? "") ?? .single }
        set { arrowModeRaw = newValue.rawValue }
    }

    var edgeColor: FlowEdgeColor {
        get { FlowEdgeColor(rawValue: colorRaw ?? "") ?? .auto }
        set { colorRaw = newValue.rawValue }
    }

    /// Resolves either the user-chosen color or an automatic semantic color (success = green, error/stop = red).
    func resolvedColor(sourceNode: FlowNode?, targetNode: FlowNode?) -> Color {
        if edgeColor != .auto {
            return edgeColor.swiftUIColor
        }

        let normalized = label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let successTokens = ["valid", "success", "pass", "yes", "true", "approved", "done", "match", "ok"]
        if successTokens.contains(where: { normalized.contains($0) }) || targetNode?.kind == .indicator {
            return FlowEdgeColor.green.swiftUIColor
        }

        let errorTokens = ["error", "fail", "invalid", "else", "false", "reject", "stop", "cancel", "deny"]
        if errorTokens.contains(where: { normalized.contains($0) }) || normalized == "no" || targetNode?.kind == .end {
            return FlowEdgeColor.red.swiftUIColor
        }

        if sourceNode?.kind == .decision && !normalized.isEmpty {
            return FlowEdgeColor.amber.swiftUIColor
        }

        return FlowEdgeColor.neutral.swiftUIColor
    }

    init(
        id: UUID = UUID(),
        sourceNodeId: UUID,
        targetNodeId: UUID,
        label: String = "",
        lineStyle: FlowEdgeLineStyle = .solid,
        arrowMode: FlowEdgeArrowMode = .single,
        edgeColor: FlowEdgeColor = .auto,
        diagram: FlowDiagram? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.sourceNodeId = sourceNodeId
        self.targetNodeId = targetNodeId
        self.label = label
        self.lineStyleRaw = lineStyle.rawValue
        self.arrowModeRaw = arrowMode.rawValue
        self.colorRaw = edgeColor.rawValue
        self.diagram = diagram
        self.createdAt = createdAt
    }
}

enum FlowDiagramSeeder {
    @discardableResult
    static func ensureDefaultDiagramIfNeeded(for project: Project, in context: ModelContext) -> FlowDiagram {
        if let existing = project.flowDiagrams.sorted(by: { $0.createdAt < $1.createdAt }).first {
            return existing
        }

        let diagram = FlowDiagram(name: "Main Flow", project: project)
        context.insert(diagram)

        let start = FlowNode(
            title: "Start",
            kind: .start,
            descriptionText: "Entry point when a new request is created.",
            x: 180,
            y: 120,
            diagram: diagram
        )
        let decision = FlowNode(
            title: "Validate",
            kind: .decision,
            tagsRaw: "name, email, type, date",
            noteText: "good flow",
            descriptionText: "Validate incoming request fields before processing.",
            x: 180,
            y: 280,
            diagram: diagram
        )
        let stopEnd = FlowNode(
            title: "Stop and notify",
            kind: .end,
            x: 470,
            y: 170,
            diagram: diagram
        )
        let actionOne = FlowNode(
            title: "Action",
            kind: .action,
            descriptionText: "Process the validated request.",
            x: 470,
            y: 295,
            diagram: diagram
        )
        let subprocess = FlowNode(
            title: "Subprocess",
            kind: .subprocess,
            descriptionText: "Extract metadata asynchronously.",
            x: 180,
            y: 460,
            diagram: diagram
        )
        let indicator = FlowNode(
            title: "Update status",
            kind: .indicator,
            x: 755,
            y: 295,
            diagram: diagram
        )

        let nodes = [start, decision, stopEnd, actionOne, subprocess, indicator]
        nodes.forEach { context.insert($0) }

        let edges = [
            FlowEdge(sourceNodeId: start.id, targetNodeId: decision.id, diagram: diagram),
            FlowEdge(sourceNodeId: decision.id, targetNodeId: stopEnd.id, label: "else", diagram: diagram),
            FlowEdge(sourceNodeId: decision.id, targetNodeId: actionOne.id, label: "if valid", diagram: diagram),
            FlowEdge(sourceNodeId: decision.id, targetNodeId: subprocess.id, lineStyle: .dashed, diagram: diagram),
            FlowEdge(sourceNodeId: actionOne.id, targetNodeId: indicator.id, label: "done", diagram: diagram)
        ]
        edges.forEach { context.insert($0) }

        return diagram
    }
}
