import Foundation
import SwiftData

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
