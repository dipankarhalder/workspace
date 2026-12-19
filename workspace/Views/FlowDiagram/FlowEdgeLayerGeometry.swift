import SwiftUI

struct EdgeGeometry {
    let start: CGPoint
    let end: CGPoint
    let isHorizontal: Bool
    let startAngle: CGFloat
    let endAngle: CGFloat

    var midpoint: CGPoint {
        CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
    }
}

extension FlowEdgeLayer {
    func strokeStyle(for style: FlowEdgeLineStyle, lineWidth: CGFloat) -> StrokeStyle {
        switch style {
        case .solid:
            return StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        case .dashed:
            return StrokeStyle(
                lineWidth: lineWidth,
                lineCap: .round,
                lineJoin: .round,
                dash: [7 * zoomScale, 5 * zoomScale]
            )
        }
    }

    func screenCenter(for node: FlowNode) -> CGPoint {
        CGPoint(
            x: node.x * zoomScale + panOffset.width,
            y: node.y * zoomScale + panOffset.height
        )
    }

    func size(for node: FlowNode) -> CGSize {
        if let measured = nodeSizes[node.id] {
            return measured
        }
        let base = node.kind.defaultSize
        return CGSize(width: base.width * zoomScale, height: base.height * zoomScale)
    }

    func edgeGeometry(source: FlowNode, target: FlowNode) -> EdgeGeometry {
        let sSize = size(for: source)
        let tSize = size(for: target)

        let sCenter = screenCenter(for: source)
        let tCenter = screenCenter(for: target)
        let dx = tCenter.x - sCenter.x
        let dy = tCenter.y - sCenter.y

        if abs(dx) > abs(dy) * 0.75 && abs(dx) > 40 * zoomScale {
            if dx >= 0 {
                let start = CGPoint(x: sCenter.x + sSize.width / 2, y: sCenter.y)
                let end = CGPoint(x: tCenter.x - tSize.width / 2 - 2 * zoomScale, y: tCenter.y)
                return EdgeGeometry(start: start, end: end, isHorizontal: true, startAngle: .pi, endAngle: 0)
            } else {
                let start = CGPoint(x: sCenter.x - sSize.width / 2, y: sCenter.y)
                let end = CGPoint(x: tCenter.x + tSize.width / 2 + 2 * zoomScale, y: tCenter.y)
                return EdgeGeometry(start: start, end: end, isHorizontal: true, startAngle: 0, endAngle: .pi)
            }
        } else {
            if dy >= 0 {
                let start = CGPoint(x: sCenter.x, y: sCenter.y + sSize.height / 2)
                let end = CGPoint(x: tCenter.x, y: tCenter.y - tSize.height / 2 - 2 * zoomScale)
                return EdgeGeometry(start: start, end: end, isHorizontal: false, startAngle: -.pi / 2, endAngle: .pi / 2)
            } else {
                let start = CGPoint(x: sCenter.x, y: sCenter.y - sSize.height / 2)
                let end = CGPoint(x: tCenter.x, y: tCenter.y + tSize.height / 2 + 2 * zoomScale)
                return EdgeGeometry(start: start, end: end, isHorizontal: false, startAngle: .pi / 2, endAngle: -.pi / 2)
            }
        }
    }

    func draftGeometry(source: FlowNode, to point: CGPoint) -> EdgeGeometry {
        let sSize = size(for: source)
        let sCenter = screenCenter(for: source)
        let dx = point.x - sCenter.x
        let dy = point.y - sCenter.y

        if abs(dx) > abs(dy) * 0.75 {
            if dx >= 0 {
                let start = CGPoint(x: sCenter.x + sSize.width / 2, y: sCenter.y)
                return EdgeGeometry(start: start, end: point, isHorizontal: true, startAngle: .pi, endAngle: 0)
            } else {
                let start = CGPoint(x: sCenter.x - sSize.width / 2, y: sCenter.y)
                return EdgeGeometry(start: start, end: point, isHorizontal: true, startAngle: 0, endAngle: .pi)
            }
        } else {
            if dy >= 0 {
                let start = CGPoint(x: sCenter.x, y: sCenter.y + sSize.height / 2)
                return EdgeGeometry(start: start, end: point, isHorizontal: false, startAngle: -.pi / 2, endAngle: .pi / 2)
            } else {
                let start = CGPoint(x: sCenter.x, y: sCenter.y - sSize.height / 2)
                return EdgeGeometry(start: start, end: point, isHorizontal: false, startAngle: .pi / 2, endAngle: -.pi / 2)
            }
        }
    }

    func appendOrthogonalElbowPath(_ path: inout Path, from start: CGPoint, to end: CGPoint, horizontal: Bool) {
        path.move(to: start)
        let maxR = 14 * zoomScale

        if horizontal {
            let midX = (start.x + end.x) / 2
            let dy = end.y - start.y
            if abs(dy) < 4 * zoomScale {
                path.addLine(to: end)
                return
            }
            let r = min(maxR, abs(midX - start.x), abs(end.x - midX), abs(dy) / 2)
            let p1 = CGPoint(x: midX, y: start.y)
            let p2 = CGPoint(x: midX, y: end.y)
            path.addArc(tangent1End: p1, tangent2End: p2, radius: max(0, r))
            path.addArc(tangent1End: p2, tangent2End: end, radius: max(0, r))
            path.addLine(to: end)
        } else {
            let midY = (start.y + end.y) / 2
            let dx = end.x - start.x
            if abs(dx) < 4 * zoomScale {
                path.addLine(to: end)
                return
            }
            let r = min(maxR, abs(midY - start.y), abs(end.y - midY), abs(dx) / 2)
            let p1 = CGPoint(x: start.x, y: midY)
            let p2 = CGPoint(x: end.x, y: midY)
            path.addArc(tangent1End: p1, tangent2End: p2, radius: max(0, r))
            path.addArc(tangent1End: p2, tangent2End: end, radius: max(0, r))
            path.addLine(to: end)
        }
    }

    /// Appends an open line-stroked chevron arrowhead so the arrow matches the exact stroke color and weight of the line.
    func appendLineArrow(_ path: inout Path, at tip: CGPoint, pointingIn angle: CGFloat) {
        let length = 8.5 * max(0.85, min(zoomScale, 1.5))
        let spread: CGFloat = .pi / 5.2
        let p1 = CGPoint(
            x: tip.x - length * cos(angle - spread),
            y: tip.y - length * sin(angle - spread)
        )
        let p2 = CGPoint(
            x: tip.x - length * cos(angle + spread),
            y: tip.y - length * sin(angle + spread)
        )

        path.move(to: p1)
        path.addLine(to: tip)
        path.addLine(to: p2)
    }
}
