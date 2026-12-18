import Foundation
import GeometryKernel

// MARK: - RepeatUnitType

public enum RepeatUnitType: String, CaseIterable, Codable, Sendable {
    case square
    case hexagon

    public var title: String {
        switch self {
        case .square: "Square"
        case .hexagon: "Hexagon"
        }
    }

    public var symmetryLabel: String {
        switch self {
        case .square: "4-FOLD"
        case .hexagon: "6-FOLD"
        }
    }

    public var contactAngleRange: ClosedRange<Double> {
        switch self {
        case .square: ParametricPatternEngine.squareAngleRange
        case .hexagon: ParametricPatternEngine.hexagonAngleRange
        }
    }

    public var defaultContactAngle: Double {
        switch self {
        case .square: ParametricPatternEngine.defaultContactAngle
        case .hexagon: ParametricPatternEngine.defaultHexagonContactAngle
        }
    }
}

// MARK: - ParametricPatternResult

public struct ParametricPatternResult: Sendable {
    public var entities: [RenderableEntity]
    public var bounds: Bounds2

    public static let empty = ParametricPatternResult(
        entities: [],
        bounds: Bounds2(minX: -1, minY: -1, maxX: 1, maxY: 1)
    )

    public func asConstructionResult() -> ConstructionResult {
        let step = ConstructionStepRecord(
            index: 1,
            title: "Parametric Pattern",
            detail: "",
            revealedEntityIDs: entities.map(\.id),
            focusEntityIDs: []
        )
        return ConstructionResult(
            title: "Parametric Pattern",
            summary: "",
            steps: [step],
            entities: entities,
            bounds: bounds,
            snapTargets: [],
            annotations: []
        )
    }
}

// MARK: - Engine

public enum ParametricPatternEngine {
    public static let squareAngleRange: ClosedRange<Double> = 15...72
    public static let hexagonAngleRange: ClosedRange<Double> = 10...70
    public static let defaultContactAngle: Double = 22.5
    public static let defaultHexagonContactAngle: Double = 30

    public static func build(
        repeatUnit: RepeatUnitType,
        contactAngle: Double,
        tileCount: Int = 5
    ) -> ParametricPatternResult {
        switch repeatUnit {
        case .square:
            return buildSquare(contactAngleDegrees: contactAngle, tileCount: tileCount)
        case .hexagon:
            return buildHexagon(contactAngleDegrees: contactAngle, tileCount: tileCount)
        }
    }

    // MARK: Units

    private static func buildSquare(contactAngleDegrees degrees: Double, tileCount: Int) -> ParametricPatternResult {
        let half: Double = 0.5

        let unitSquare = Polygon2(vertices: [
            Point2(x: half, y: -half),
            Point2(x: half, y: half),
            Point2(x: -half, y: half),
            Point2(x: -half, y: -half)
        ])
        var scaffold: [RenderableEntity] = [
            makeEntity(id: "sq", role: .guide, style: ConstructionStyles.guide, element: .polygon(unitSquare)),
            makeEntity(id: "ic", role: .guide, style: ConstructionStyles.guide,
                       element: .circle(Circle2(center: .zero, radius: half)))
        ]

        let ax = half * 0.99
        for (id, s, e) in [
            ("ax.h",  Point2(x: -ax, y: 0),   Point2(x: ax, y: 0)),
            ("ax.v",  Point2(x: 0,  y: -ax),  Point2(x: 0, y: ax)),
            ("ax.d1", Point2(x: -ax, y: -ax), Point2(x: ax, y: ax)),
            ("ax.d2", Point2(x: -ax, y: ax),  Point2(x: ax, y: -ax))
        ] as [(String, Point2, Point2)] {
            scaffold.append(makeEntity(id: id, role: .guide, style: ConstructionStyles.axis,
                                       element: .lineSegment(LineSegment2(start: s, end: e))))
        }

        // Contact points: (id, point, inward normal)
        let contactData: [(String, Point2, Vector2)] = [
            ("cp.r", Point2(x:  half, y: 0),    Vector2(dx: -1, dy:  0)),
            ("cp.t", Point2(x: 0,    y:  half), Vector2(dx:  0, dy: -1)),
            ("cp.l", Point2(x: -half, y: 0),   Vector2(dx:  1, dy:  0)),
            ("cp.b", Point2(x: 0,    y: -half), Vector2(dx:  0, dy:  1))
        ]
        for (id, pt, _) in contactData {
            scaffold.append(makeEntity(id: id, role: .guide, style: ConstructionStyles.controlPoint,
                                       element: .point(pt)))
        }

        let unit = buildPICUnit(
            polygon: unitSquare,
            contactData: contactData.map { ($0.1, $0.2) },
            contactAngleDegrees: degrees,
            scaffold: scaffold
        )

        let n = max(1, tileCount)
        let halfN = n / 2
        var allEntities: [RenderableEntity] = []

        for row in -halfN...halfN {
            for col in -halfN...halfN {
                let transform = PlanarTransform.translation(x: Double(col), y: Double(row))
                append(unit: unit, transformedBy: transform, suffix: "\(row)_\(col)", to: &allEntities)
            }
        }

        let bounds = boundsForEntities(allEntities)
            .inset(by: max(1, Double(n)) * 0.1)

        return ParametricPatternResult(entities: allEntities, bounds: bounds)
    }

    private static func buildHexagon(contactAngleDegrees degrees: Double, tileCount: Int) -> ParametricPatternResult {
        let radius: Double = 0.5
        let unitHexagon = Polygon2.regular(sides: 6, radius: radius)

        var scaffold: [RenderableEntity] = [
            makeEntity(id: "hex", role: .guide, style: ConstructionStyles.guide, element: .polygon(unitHexagon)),
            makeEntity(id: "ic", role: .guide, style: ConstructionStyles.guide,
                       element: .circle(Circle2(center: .zero, radius: radius)))
        ]

        for (i, vertex) in unitHexagon.vertices.enumerated() {
            scaffold.append(makeEntity(id: "vx.\(i)", role: .guide, style: ConstructionStyles.controlPoint,
                                       element: .point(vertex)))
        }

        let contactData = unitHexagon.edges.compactMap { edge -> (Point2, Vector2)? in
            let midpoint = edge.midpoint
            guard let normal = Vector2.between(midpoint, .zero).normalized() else {
                return nil
            }
            return (midpoint, normal)
        }

        for (i, contact) in contactData.enumerated() {
            scaffold.append(makeEntity(id: "cp.\(i)", role: .guide, style: ConstructionStyles.controlPoint,
                                       element: .point(contact.0)))
        }

        let unit = buildPICUnit(
            polygon: unitHexagon,
            contactData: contactData,
            contactAngleDegrees: degrees,
            scaffold: scaffold
        )

        let n = max(1, tileCount)
        let halfN = n / 2
        let horizontalSpacing = radius * 1.5
        let verticalSpacing = radius * sqrt(3)
        var allEntities: [RenderableEntity] = []

        for col in -halfN...halfN {
            for row in -halfN...halfN {
                let yOffset = col.isMultiple(of: 2) ? 0 : verticalSpacing / 2
                let transform = PlanarTransform.translation(
                    x: Double(col) * horizontalSpacing,
                    y: (Double(row) * verticalSpacing) + yOffset
                )
                append(unit: unit, transformedBy: transform, suffix: "\(row)_\(col)", to: &allEntities)
            }
        }

        let bounds = boundsForEntities(allEntities)
            .inset(by: max(1, Double(n)) * 0.1)

        return ParametricPatternResult(entities: allEntities, bounds: bounds)
    }

    // MARK: Helpers

    private struct ContactLine {
        var contactPoint: Point2
        var line: Line2
    }

    private struct PICUnit {
        var scaffold: [RenderableEntity]
        var ornament: [RenderableEntity]
    }

    private static func buildPICUnit(
        polygon: Polygon2,
        contactData: [(Point2, Vector2)],
        contactAngleDegrees degrees: Double,
        scaffold initialScaffold: [RenderableEntity]
    ) -> PICUnit {
        let theta = degrees * .pi / 180.0
        var scaffold = initialScaffold

        let contactLines = contactData.flatMap { pt, normal in
            [1.0, -1.0].map { sign in
                let t = sign * theta
                let dir = Vector2(
                    dx: normal.dx * cos(t) - normal.dy * sin(t),
                    dy: normal.dx * sin(t) + normal.dy * cos(t)
                )
                return ContactLine(contactPoint: pt, line: Line2(point: pt, direction: dir))
            }
        }

        for (i, cl) in contactLines.enumerated() {
            let exitPt = lineExitPoint(from: cl.contactPoint, direction: cl.line.direction, in: polygon)
            scaffold.append(makeEntity(
                id: "cl.\(i)", role: .guide, style: ConstructionStyles.guide,
                element: .lineSegment(LineSegment2(start: cl.contactPoint, end: exitPt))
            ))
        }

        var interiorPoints: [Point2] = []
        for i in contactLines.indices {
            for j in contactLines.indices where j > i {
                guard case .point(let pt) = GeometryIntersections.intersect(contactLines[i].line, contactLines[j].line)
                else { continue }
                guard contains(point: pt, in: polygon, tolerance: 1e-6, includingBoundary: false) else { continue }
                guard !interiorPoints.contains(where: { $0.isAlmostEqual(to: pt, tolerance: 1e-6) }) else { continue }
                interiorPoints.append(pt)
            }
        }

        for (i, pt) in interiorPoints.enumerated() {
            scaffold.append(makeEntity(id: "xi.\(i)", role: .guide, style: ConstructionStyles.controlPoint,
                                       element: .point(pt)))
        }

        var ornamentSegments: [LineSegment2] = []
        for cl in contactLines {
            var hits: [(point: Point2, t: Double)] = []
            for pt in interiorPoints {
                let t = cl.line.projectedParameter(for: pt)
                guard t > 1e-6 else { continue }
                guard cl.line.point(at: t).isAlmostEqual(to: pt, tolerance: 1e-5) else { continue }
                hits.append((pt, t))
            }
            hits.sort { $0.t < $1.t }

            guard let first = hits.first else { continue }
            ornamentSegments.append(LineSegment2(start: cl.contactPoint, end: first.point))
            for k in 1..<hits.count {
                ornamentSegments.append(LineSegment2(start: hits[k - 1].point, end: hits[k].point))
            }
        }

        let ornament: [RenderableEntity] = ornamentSegments.enumerated().map { i, seg in
            makeEntity(id: "orn.\(i)", role: .finalPattern, style: ConstructionStyles.finalPattern,
                       element: .lineSegment(seg))
        }

        return PICUnit(scaffold: scaffold, ornament: ornament)
    }

    private static func makeEntity(
        id: String,
        role: ConstructionLayerRole,
        style: RenderStyle,
        element: GeometryElement
    ) -> RenderableEntity {
        RenderableEntity(id: id, role: role, style: style, element: element, minimumVisibleStep: 0)
    }

    private static func append(unit: PICUnit, transformedBy transform: PlanarTransform, suffix: String, to entities: inout [RenderableEntity]) {
        if transform == .identity {
            entities.append(contentsOf: unit.scaffold)
            entities.append(contentsOf: unit.ornament)
            return
        }

        entities.append(contentsOf: unit.scaffold.map { $0.applying(transform, idSuffix: suffix) })
        entities.append(contentsOf: unit.ornament.map { $0.applying(transform, idSuffix: suffix) })
    }

    private static func lineExitPoint(from start: Point2, direction: Vector2, in polygon: Polygon2) -> Point2 {
        let line = Line2(point: start, direction: direction)
        var candidates: [(point: Point2, t: Double)] = []

        for edge in polygon.edges {
            guard let edgeLine = edge.line else { continue }
            guard case .point(let point) = GeometryIntersections.intersect(line, edgeLine) else { continue }

            let rayT = line.projectedParameter(for: point)
            guard rayT > 1e-6 else { continue }

            let edgeT = edgeLine.projectedParameter(for: point)
            guard (-1e-6...(1 + 1e-6)).contains(edgeT) else { continue }

            candidates.append((point, rayT))
        }

        guard let nearest = candidates.min(by: { $0.t < $1.t }) else {
            return start + direction
        }
        return nearest.point
    }

    private static func contains(
        point: Point2,
        in polygon: Polygon2,
        tolerance: Double = geometryEpsilon,
        includingBoundary: Bool = true
    ) -> Bool {
        guard polygon.vertices.count >= 3 else { return false }

        for edge in polygon.edges {
            guard let line = edge.line else { continue }
            let edgeParameter = line.projectedParameter(for: point)
            let projection = line.point(at: edgeParameter)
            if projection.isAlmostEqual(to: point, tolerance: tolerance),
               (-tolerance...(1 + tolerance)).contains(edgeParameter) {
                return includingBoundary
            }
        }

        var isInside = false
        let vertices = polygon.vertices
        var previous = vertices[vertices.count - 1]

        for current in vertices {
            let crossesY = (current.y > point.y) != (previous.y > point.y)
            if crossesY {
                let xIntersection = ((previous.x - current.x) * (point.y - current.y) / (previous.y - current.y)) + current.x
                if point.x < xIntersection {
                    isInside.toggle()
                }
            }
            previous = current
        }

        return isInside
    }

    private static func boundsForEntities(_ entities: [RenderableEntity]) -> Bounds2 {
        var points: [Point2] = []

        for entity in entities {
            switch entity.element {
            case .point(let point):
                points.append(point)
            case .lineSegment(let segment):
                points.append(segment.start)
                points.append(segment.end)
            case .circle(let circle):
                points.append(Point2(x: circle.center.x - circle.radius, y: circle.center.y - circle.radius))
                points.append(Point2(x: circle.center.x + circle.radius, y: circle.center.y + circle.radius))
            case .polygon(let polygon):
                points.append(contentsOf: polygon.vertices)
            case .polyline(let polylinePoints, _):
                points.append(contentsOf: polylinePoints)
            case .label(_, let anchor):
                points.append(anchor)
            }
        }

        return Bounds2(points: points)
    }
}

// MARK: - GeometryElement transform

extension GeometryElement {
    func applying(_ transform: PlanarTransform) -> GeometryElement {
        switch self {
        case .point(let p):
            return .point(p.applying(transform))
        case .lineSegment(let s):
            return .lineSegment(s.applying(transform))
        case .circle(let c):
            return .circle(Circle2(center: c.center.applying(transform), radius: c.radius))
        case .polygon(let p):
            return .polygon(p.applying(transform))
        case .polyline(let pts, let closed):
            return .polyline(pts.map { $0.applying(transform) }, closed: closed)
        case .label(let text, let anchor):
            return .label(text, anchor: anchor.applying(transform))
        }
    }
}

// MARK: - RenderableEntity transform

extension RenderableEntity {
    func applying(_ transform: PlanarTransform, idSuffix: String) -> RenderableEntity {
        RenderableEntity(
            id: "\(id)_\(idSuffix)",
            role: role,
            style: style,
            element: element.applying(transform),
            minimumVisibleStep: minimumVisibleStep,
            maximumVisibleStep: maximumVisibleStep
        )
    }
}
