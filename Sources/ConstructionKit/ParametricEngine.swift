import Foundation
import GeometryKernel

// MARK: - RepeatUnitType

public enum RepeatUnitType: String, CaseIterable, Codable, Sendable {
    case square

    public var title: String {
        switch self {
        case .square: "Square"
        }
    }

    public var symmetryLabel: String {
        switch self {
        case .square: "4-FOLD"
        }
    }

    public var contactAngleRange: ClosedRange<Double> {
        switch self {
        case .square: ParametricPatternEngine.squareAngleRange
        }
    }

    public var defaultContactAngle: Double {
        switch self {
        case .square: ParametricPatternEngine.defaultContactAngle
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
    public static let defaultContactAngle: Double = 22.5

    public static func build(
        repeatUnit: RepeatUnitType,
        contactAngle: Double,
        tileCount: Int = 5
    ) -> ParametricPatternResult {
        switch repeatUnit {
        case .square:
            return buildSquare(contactAngleDegrees: contactAngle, tileCount: tileCount)
        }
    }

    // MARK: Square unit

    private static func buildSquare(contactAngleDegrees degrees: Double, tileCount: Int) -> ParametricPatternResult {
        let theta = degrees * .pi / 180.0
        let half: Double = 0.5

        // --- Scaffold entities for one tile ---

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

        // --- Build contact lines (8 total: 2 per edge) ---

        struct ContactLine {
            var contactPoint: Point2
            var line: Line2
        }

        var contactLines: [ContactLine] = []
        for (_, pt, normal) in contactData {
            for sign in [1.0, -1.0] {
                let t = sign * theta
                let dir = Vector2(
                    dx: normal.dx * cos(t) - normal.dy * sin(t),
                    dy: normal.dx * sin(t) + normal.dy * cos(t)
                )
                contactLines.append(ContactLine(contactPoint: pt, line: Line2(point: pt, direction: dir)))
            }
        }

        // Draw scaffold guide lines from contact point inward to the opposite edge
        for (i, cl) in contactLines.enumerated() {
            let exitPt = lineExitPoint(from: cl.contactPoint, direction: cl.line.direction, halfSize: half)
            scaffold.append(makeEntity(
                id: "cl.\(i)", role: .guide, style: ConstructionStyles.guide,
                element: .lineSegment(LineSegment2(start: cl.contactPoint, end: exitPt))
            ))
        }

        // --- Interior intersections ---

        var interiorPoints: [Point2] = []
        let interior = half - 1e-4

        for i in contactLines.indices {
            for j in contactLines.indices where j > i {
                guard case .point(let pt) = GeometryIntersections.intersect(contactLines[i].line, contactLines[j].line)
                else { continue }
                guard abs(pt.x) < interior, abs(pt.y) < interior else { continue }
                guard !interiorPoints.contains(where: { $0.isAlmostEqual(to: pt, tolerance: 1e-6) }) else { continue }
                interiorPoints.append(pt)
            }
        }

        for (i, pt) in interiorPoints.enumerated() {
            scaffold.append(makeEntity(id: "xi.\(i)", role: .guide, style: ConstructionStyles.controlPoint,
                                       element: .point(pt)))
        }

        // --- Ornament segments ---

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

        // --- Tessellation ---

        let n = max(1, tileCount)
        let halfN = n / 2
        var allEntities: [RenderableEntity] = []

        for row in -halfN...halfN {
            for col in -halfN...halfN {
                if row == 0 && col == 0 {
                    allEntities.append(contentsOf: scaffold)
                    allEntities.append(contentsOf: ornament)
                } else {
                    let transform = PlanarTransform.translation(x: Double(col), y: Double(row))
                    let suffix = "\(row)_\(col)"
                    allEntities.append(contentsOf: scaffold.map { $0.applying(transform, idSuffix: suffix) })
                    allEntities.append(contentsOf: ornament.map { $0.applying(transform, idSuffix: suffix) })
                }
            }
        }

        let extent = Double(halfN) + half
        let contentBounds = Bounds2(minX: -extent, minY: -extent, maxX: extent, maxY: extent)
        let bounds = contentBounds.inset(by: contentBounds.largestDimension * 0.1)

        return ParametricPatternResult(entities: allEntities, bounds: bounds)
    }

    // MARK: Helpers

    private static func makeEntity(
        id: String,
        role: ConstructionLayerRole,
        style: RenderStyle,
        element: GeometryElement
    ) -> RenderableEntity {
        RenderableEntity(id: id, role: role, style: style, element: element, minimumVisibleStep: 0)
    }

    private static func lineExitPoint(from start: Point2, direction: Vector2, halfSize h: Double) -> Point2 {
        var candidates: [Double] = []

        if abs(direction.dx) > geometryEpsilon {
            for targetX in [-h, h] {
                let t = (targetX - start.x) / direction.dx
                guard t > geometryEpsilon else { continue }
                let y = start.y + t * direction.dy
                if abs(y) <= h + 1e-6 { candidates.append(t) }
            }
        }
        if abs(direction.dy) > geometryEpsilon {
            for targetY in [-h, h] {
                let t = (targetY - start.y) / direction.dy
                guard t > geometryEpsilon else { continue }
                let x = start.x + t * direction.dx
                if abs(x) <= h + 1e-6 { candidates.append(t) }
            }
        }

        guard let t = candidates.min() else {
            return start + direction * h
        }
        return start + direction * t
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
