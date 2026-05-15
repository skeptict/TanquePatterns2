import Foundation

public let geometryEpsilon = 1.0e-8

public struct Point2: Hashable, Sendable, Codable {
    public var x: Double
    public var y: Double

    public static let zero = Point2(x: 0, y: 0)

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public func distance(to other: Point2) -> Double {
        hypot(other.x - x, other.y - y)
    }

    public func midpoint(to other: Point2) -> Point2 {
        Point2(x: (x + other.x) / 2, y: (y + other.y) / 2)
    }

    public func translated(by vector: Vector2) -> Point2 {
        self + vector
    }

    public func rotated(around anchor: Point2 = .zero, by angle: Double) -> Point2 {
        let translated = self - anchor
        let cosine = cos(angle)
        let sine = sin(angle)
        let rotated = Vector2(
            dx: translated.dx * cosine - translated.dy * sine,
            dy: translated.dx * sine + translated.dy * cosine
        )
        return anchor + rotated
    }

    public func isAlmostEqual(to other: Point2, tolerance: Double = geometryEpsilon) -> Bool {
        distance(to: other) <= tolerance
    }
}

public struct Vector2: Hashable, Sendable, Codable {
    public var dx: Double
    public var dy: Double

    public static let zero = Vector2(dx: 0, dy: 0)

    public init(dx: Double, dy: Double) {
        self.dx = dx
        self.dy = dy
    }

    public var lengthSquared: Double {
        dx * dx + dy * dy
    }

    public var length: Double {
        sqrt(lengthSquared)
    }

    public func normalized(tolerance: Double = geometryEpsilon) -> Vector2? {
        guard length > tolerance else {
            return nil
        }

        return Vector2(dx: dx / length, dy: dy / length)
    }

    public func dot(_ other: Vector2) -> Double {
        dx * other.dx + dy * other.dy
    }

    public func cross(_ other: Vector2) -> Double {
        dx * other.dy - dy * other.dx
    }

    public var perpendicular: Vector2 {
        Vector2(dx: -dy, dy: dx)
    }

    public static func between(_ start: Point2, _ end: Point2) -> Vector2 {
        end - start
    }
}

public struct Bounds2: Hashable, Sendable {
    public var minX: Double
    public var minY: Double
    public var maxX: Double
    public var maxY: Double

    public static let zero = Bounds2(minX: 0, minY: 0, maxX: 0, maxY: 0)

    public init(minX: Double, minY: Double, maxX: Double, maxY: Double) {
        self.minX = minX
        self.minY = minY
        self.maxX = maxX
        self.maxY = maxY
    }

    public init(points: [Point2]) {
        guard let first = points.first else {
            self = .zero
            return
        }

        var minX = first.x
        var minY = first.y
        var maxX = first.x
        var maxY = first.y

        for point in points.dropFirst() {
            minX = Swift.min(minX, point.x)
            minY = Swift.min(minY, point.y)
            maxX = Swift.max(maxX, point.x)
            maxY = Swift.max(maxY, point.y)
        }

        self.init(minX: minX, minY: minY, maxX: maxX, maxY: maxY)
    }

    public var width: Double {
        maxX - minX
    }

    public var height: Double {
        maxY - minY
    }

    public var center: Point2 {
        Point2(x: (minX + maxX) / 2, y: (minY + maxY) / 2)
    }

    public var largestDimension: Double {
        Swift.max(width, height)
    }

    public func union(_ other: Bounds2) -> Bounds2 {
        Bounds2(
            minX: Swift.min(minX, other.minX),
            minY: Swift.min(minY, other.minY),
            maxX: Swift.max(maxX, other.maxX),
            maxY: Swift.max(maxY, other.maxY)
        )
    }

    public func inset(by amount: Double) -> Bounds2 {
        Bounds2(minX: minX - amount, minY: minY - amount, maxX: maxX + amount, maxY: maxY + amount)
    }
}

public struct Line2: Hashable, Sendable, Codable {
    public var point: Point2
    public var direction: Vector2

    public init(point: Point2, direction: Vector2) {
        self.point = point
        self.direction = direction
    }

    public static func through(_ start: Point2, _ end: Point2, tolerance: Double = geometryEpsilon) -> Line2? {
        let direction = Vector2.between(start, end)
        guard direction.length > tolerance else {
            return nil
        }

        return Line2(point: start, direction: direction)
    }

    public func point(at parameter: Double) -> Point2 {
        point + (direction * parameter)
    }

    public func projectedParameter(for target: Point2) -> Double {
        let delta = target - point
        let denominator = direction.lengthSquared
        guard denominator > geometryEpsilon else {
            return 0
        }

        return delta.dot(direction) / denominator
    }

    public func projectedPoint(_ target: Point2) -> Point2 {
        point(at: projectedParameter(for: target))
    }
}

public struct LineSegment2: Hashable, Sendable, Codable {
    public var start: Point2
    public var end: Point2

    public init(start: Point2, end: Point2) {
        self.start = start
        self.end = end
    }

    public var length: Double {
        start.distance(to: end)
    }

    public var midpoint: Point2 {
        start.midpoint(to: end)
    }

    public var bounds: Bounds2 {
        Bounds2(points: [start, end])
    }

    public var line: Line2? {
        Line2.through(start, end)
    }
}

public struct Ray2: Hashable, Sendable, Codable {
    public var origin: Point2
    public var direction: Vector2

    public init(origin: Point2, direction: Vector2) {
        self.origin = origin
        self.direction = direction
    }
}

public struct Circle2: Hashable, Sendable, Codable {
    public var center: Point2
    public var radius: Double

    public init(center: Point2, radius: Double) {
        self.center = center
        self.radius = radius
    }

    public func point(at angle: Double) -> Point2 {
        Point2(
            x: center.x + cos(angle) * radius,
            y: center.y + sin(angle) * radius
        )
    }

    public var bounds: Bounds2 {
        Bounds2(
            minX: center.x - radius,
            minY: center.y - radius,
            maxX: center.x + radius,
            maxY: center.y + radius
        )
    }
}

public struct Polygon2: Hashable, Sendable, Codable {
    public var vertices: [Point2]

    public init(vertices: [Point2]) {
        self.vertices = vertices
    }

    public static func regular(
        sides: Int,
        center: Point2 = .zero,
        radius: Double,
        rotation: Double = 0
    ) -> Polygon2 {
        precondition(sides >= 3, "A polygon requires at least three sides.")

        let increment = (2 * Double.pi) / Double(sides)
        let points = (0..<sides).map { index in
            let angle = rotation + increment * Double(index)
            return Point2(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
        }

        return Polygon2(vertices: points)
    }

    public var bounds: Bounds2 {
        Bounds2(points: vertices)
    }

    public var centroid: Point2 {
        guard !vertices.isEmpty else {
            return .zero
        }

        let totals = vertices.reduce((x: 0.0, y: 0.0)) { partialResult, point in
            (partialResult.x + point.x, partialResult.y + point.y)
        }

        return Point2(
            x: totals.x / Double(vertices.count),
            y: totals.y / Double(vertices.count)
        )
    }

    public var edges: [LineSegment2] {
        guard vertices.count >= 2 else {
            return []
        }

        return vertices.indices.map { index in
            let nextIndex = (index + 1) % vertices.count
            return LineSegment2(start: vertices[index], end: vertices[nextIndex])
        }
    }
}

public struct RadialDivision2: Hashable, Sendable, Codable {
    public var center: Point2
    public var radius: Double
    public var count: Int
    public var rotation: Double

    public init(center: Point2, radius: Double, count: Int, rotation: Double = 0) {
        self.center = center
        self.radius = radius
        self.count = count
        self.rotation = rotation
    }

    public var points: [Point2] {
        guard count > 0 else {
            return []
        }

        let increment = (2 * Double.pi) / Double(count)
        return (0..<count).map { index in
            let angle = rotation + increment * Double(index)
            return Point2(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
        }
    }

    public var rays: [Ray2] {
        points.map { point in
            Ray2(origin: center, direction: point - center)
        }
    }
}

public func + (lhs: Point2, rhs: Vector2) -> Point2 {
    Point2(x: lhs.x + rhs.dx, y: lhs.y + rhs.dy)
}

public func - (lhs: Point2, rhs: Point2) -> Vector2 {
    Vector2(dx: lhs.x - rhs.x, dy: lhs.y - rhs.y)
}

public func + (lhs: Vector2, rhs: Vector2) -> Vector2 {
    Vector2(dx: lhs.dx + rhs.dx, dy: lhs.dy + rhs.dy)
}

public func - (lhs: Vector2, rhs: Vector2) -> Vector2 {
    Vector2(dx: lhs.dx - rhs.dx, dy: lhs.dy - rhs.dy)
}

public func * (lhs: Vector2, rhs: Double) -> Vector2 {
    Vector2(dx: lhs.dx * rhs, dy: lhs.dy * rhs)
}

public func / (lhs: Vector2, rhs: Double) -> Vector2 {
    Vector2(dx: lhs.dx / rhs, dy: lhs.dy / rhs)
}
