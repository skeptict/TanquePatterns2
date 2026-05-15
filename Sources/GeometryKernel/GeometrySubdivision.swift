import Foundation

public enum GeometrySubdivision {
    public static func subdivide(_ segment: LineSegment2, count: Int) -> [Point2] {
        guard count > 0 else {
            return []
        }

        return (0...count).map { index in
            let progress = Double(index) / Double(count)
            return Point2(
                x: segment.start.x + ((segment.end.x - segment.start.x) * progress),
                y: segment.start.y + ((segment.end.y - segment.start.y) * progress)
            )
        }
    }

    public static func midpointPolygon(for polygon: Polygon2) -> Polygon2 {
        Polygon2(vertices: polygon.edges.map(\.midpoint))
    }

    public static func insetPolygon(_ polygon: Polygon2, toward anchor: Point2? = nil, factor: Double) -> Polygon2 {
        let center = anchor ?? polygon.centroid
        return Polygon2(vertices: polygon.vertices.map { point in
            Point2(
                x: center.x + ((point.x - center.x) * factor),
                y: center.y + ((point.y - center.y) * factor)
            )
        })
    }
}
