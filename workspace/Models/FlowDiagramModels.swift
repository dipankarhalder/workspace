import AppKit
import Foundation
import SwiftData
import SwiftUI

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
