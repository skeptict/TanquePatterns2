import Testing
import GeometryKernel
@testable import ConstructionKit

@Test("square at 22.5° produces interior intersection points")
func squareProducesIntersections() throws {
    let result = ParametricPatternEngine.build(repeatUnit: .square, contactAngle: 22.5, tileCount: 1)
    let ornament = result.entities.filter { $0.role == .finalPattern }
    #expect(!ornament.isEmpty)
}

@Test("square at 22.5° intersection points exhibit 4-fold symmetry")
func squareFourfoldSymmetry() throws {
    let result = ParametricPatternEngine.build(repeatUnit: .square, contactAngle: 22.5, tileCount: 1)
    let points = result.entities
        .filter { $0.role == .guide }
        .compactMap { entity -> Point2? in
            if case .point(let p) = entity.element, entity.id.hasPrefix("xi.") { return p }
            return nil
        }

    guard !points.isEmpty else { return }

    for pt in points {
        let rotated = Point2(x: -pt.y, y: pt.x)  // 90° rotation
        let found = points.contains { $0.isAlmostEqual(to: rotated, tolerance: 1e-5) }
        #expect(found, "Expected rotated point \(rotated) from \(pt) to be in the set")
    }
}

@Test("square at angle extremes produces non-empty result")
func squareExtremeAngles() throws {
    for angle in [15.0, 72.0] {
        let result = ParametricPatternEngine.build(repeatUnit: .square, contactAngle: angle, tileCount: 1)
        #expect(!result.entities.isEmpty)
        #expect(result.bounds.width > 0)
    }
}

@Test("tileCount scales entity count")
func tileCountScaling() throws {
    let single = ParametricPatternEngine.build(repeatUnit: .square, contactAngle: 22.5, tileCount: 1)
    let tiled  = ParametricPatternEngine.build(repeatUnit: .square, contactAngle: 22.5, tileCount: 3)
    #expect(tiled.entities.count > single.entities.count)
}

@Test("hexagon produces ornament at default angle")
func hexagonProducesOrnament() throws {
    let result = ParametricPatternEngine.build(repeatUnit: .hexagon, contactAngle: 30, tileCount: 1)
    let ornament = result.entities.filter { $0.role == .finalPattern }
    #expect(!ornament.isEmpty)
}

@Test("hexagon intersections lie inside the unit hexagon")
func hexagonIntersectionsInsideUnit() throws {
    let result = ParametricPatternEngine.build(repeatUnit: .hexagon, contactAngle: 30, tileCount: 1)
    let unitHexagon = Polygon2.regular(sides: 6, radius: 0.5)
    let interior = result.entities
        .filter { $0.id.hasPrefix("xi.") }
        .compactMap { entity -> Point2? in
            if case .point(let p) = entity.element { return p }
            return nil
        }

    #expect(!interior.isEmpty)
    for pt in interior {
        #expect(contains(pt, in: unitHexagon, includingBoundary: false),
                "Intersection \(pt) lies outside the unit hexagon")
    }
}

@Test("hexagon intersections exhibit 6-fold symmetry")
func hexagonSixfoldSymmetry() throws {
    let result = ParametricPatternEngine.build(repeatUnit: .hexagon, contactAngle: 30, tileCount: 1)
    let points = result.entities
        .filter { $0.role == .guide }
        .compactMap { entity -> Point2? in
            if case .point(let p) = entity.element, entity.id.hasPrefix("xi.") { return p }
            return nil
        }

    #expect(!points.isEmpty)
    for pt in points {
        let rotated = pt.rotated(by: .pi / 3)
        let found = points.contains { $0.isAlmostEqual(to: rotated, tolerance: 1e-5) }
        #expect(found, "Expected rotated point \(rotated) from \(pt) to be in the set")
    }
}

@Test("hexagon tileCount scales entity count")
func hexagonTileCountScaling() throws {
    let single = ParametricPatternEngine.build(repeatUnit: .hexagon, contactAngle: 30, tileCount: 1)
    let tiled  = ParametricPatternEngine.build(repeatUnit: .hexagon, contactAngle: 30, tileCount: 3)
    #expect(tiled.entities.count > single.entities.count)
}

@Test("hexagon hides scaffold when guides are disabled")
func hexagonGuidesToggleLeavesFinalPattern() throws {
    let parametric = ParametricPatternEngine.build(repeatUnit: .hexagon, contactAngle: 30, tileCount: 1)
    let result = parametric.asConstructionResult()
    let visible = result.visibleEntities(at: 1, showsGuides: false, showsAnnotations: false)

    #expect(!visible.isEmpty)
    #expect(visible.allSatisfy { $0.role == .finalPattern })
}

@Test("all interior intersections lie inside the unit square")
func intersectionsInsideUnit() throws {
    let result = ParametricPatternEngine.build(repeatUnit: .square, contactAngle: 22.5, tileCount: 1)
    let interior = result.entities
        .filter { $0.id.hasPrefix("xi.") }
        .compactMap { entity -> Point2? in
            if case .point(let p) = entity.element { return p }
            return nil
        }

    for pt in interior {
        #expect(abs(pt.x) < 0.5 && abs(pt.y) < 0.5,
                "Intersection \(pt) lies outside the unit square")
    }
}

@Test("asConstructionResult wraps all entities into a single-step result")
func asConstructionResultWraps() throws {
    let parametric = ParametricPatternEngine.build(repeatUnit: .square, contactAngle: 22.5, tileCount: 1)
    let result = parametric.asConstructionResult()
    #expect(result.steps.count == 1)
    #expect(result.entities.count == parametric.entities.count)
    let visible = result.visibleEntities(at: 1, showsGuides: true, showsAnnotations: false)
    #expect(visible.count == parametric.entities.count)
}

private func contains(_ point: Point2, in polygon: Polygon2, includingBoundary: Bool = true) -> Bool {
    let tolerance = 1e-6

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
