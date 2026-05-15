import Testing
@testable import GeometryKernel

@Test("regular polygon creates evenly distributed vertices")
func regularPolygon() {
    let polygon = Polygon2.regular(sides: 8, radius: 1)

    #expect(polygon.vertices.count == 8)
    #expect(abs(polygon.vertices[0].distance(to: .zero) - 1) < 1.0e-8)
}

@Test("line intersection resolves the center")
func lineIntersection() {
    let horizontal = Line2.through(Point2(x: -1, y: 0), Point2(x: 1, y: 0))
    let vertical = Line2.through(Point2(x: 0, y: -1), Point2(x: 0, y: 1))

    let result = GeometryIntersections.intersect(horizontal!, vertical!)

    switch result {
    case .point(let point):
        #expect(point.isAlmostEqual(to: .zero))
    default:
        Issue.record("Expected a single line intersection at the origin.")
    }
}

@Test("circle-circle intersection produces two points")
func circleCircleIntersection() {
    let intersections = GeometryIntersections.intersect(
        Circle2(center: Point2(x: -0.5, y: 0), radius: 1),
        Circle2(center: Point2(x: 0.5, y: 0), radius: 1)
    )

    #expect(intersections.count == 2)
    #expect(abs(intersections[0].y) > 0)
    #expect(abs(intersections[1].y) > 0)
}

@Test("subdivision returns endpoints and equal partitions")
func subdivision() {
    let segment = LineSegment2(start: .zero, end: Point2(x: 1, y: 0))
    let points = GeometrySubdivision.subdivide(segment, count: 4)

    #expect(points.count == 5)
    #expect(points[2].isAlmostEqual(to: Point2(x: 0.5, y: 0)))
}

@Test("snap resolver returns nearest prioritized target")
func snapping() {
    let result = SnapResolver.nearest(
        to: Point2(x: 0.03, y: 0),
        within: 0.1,
        targets: [
            SnapTarget(id: "a", point: Point2(x: 0.02, y: 0), priority: 0),
            SnapTarget(id: "b", point: .zero, priority: 5)
        ]
    )

    #expect(result?.target.id == "a")
}

@Test("constraint validator checks circle membership")
func constraints() {
    let evaluation = ConstraintValidator.evaluate(
        .onCircle(
            point: Point2(x: 0, y: 1),
            circle: Circle2(center: .zero, radius: 1),
            tolerance: 1.0e-8
        )
    )

    #expect(evaluation.isSatisfied)
}
