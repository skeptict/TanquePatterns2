import Foundation

public enum LineLineIntersection: Hashable, Sendable {
    case none
    case point(Point2)
    case coincident
}

public enum GeometryIntersections {
    public static func intersect(
        _ first: Line2,
        _ second: Line2,
        tolerance: Double = geometryEpsilon
    ) -> LineLineIntersection {
        let denominator = first.direction.cross(second.direction)
        let delta = second.point - first.point

        if abs(denominator) <= tolerance {
            if abs(delta.cross(first.direction)) <= tolerance {
                return .coincident
            }

            return .none
        }

        let firstParameter = delta.cross(second.direction) / denominator
        return .point(first.point(at: firstParameter))
    }

    public static func intersect(
        _ first: LineSegment2,
        _ second: LineSegment2,
        tolerance: Double = geometryEpsilon
    ) -> [Point2] {
        guard
            let firstLine = first.line,
            let secondLine = second.line
        else {
            return []
        }

        switch intersect(firstLine, secondLine, tolerance: tolerance) {
        case .none, .coincident:
            return []
        case .point(let point):
            let firstParameter = firstLine.projectedParameter(for: point)
            let secondParameter = secondLine.projectedParameter(for: point)
            let range = (-tolerance)...(1 + tolerance)
            guard range.contains(firstParameter), range.contains(secondParameter) else {
                return []
            }

            return [point]
        }
    }

    public static func intersect(
        _ line: Line2,
        _ circle: Circle2,
        tolerance: Double = geometryEpsilon
    ) -> [Point2] {
        let offset = line.point - circle.center
        let a = line.direction.dot(line.direction)
        let b = 2 * offset.dot(line.direction)
        let c = offset.dot(offset) - (circle.radius * circle.radius)
        let discriminant = b * b - (4 * a * c)

        if discriminant < -tolerance {
            return []
        }

        if abs(discriminant) <= tolerance {
            let t = -b / (2 * a)
            return [line.point(at: t)]
        }

        let squareRoot = sqrt(discriminant)
        let t1 = (-b - squareRoot) / (2 * a)
        let t2 = (-b + squareRoot) / (2 * a)
        let points = [line.point(at: t1), line.point(at: t2)]
        return points.sorted { lhs, rhs in
            if lhs.x == rhs.x {
                return lhs.y < rhs.y
            }

            return lhs.x < rhs.x
        }
    }

    public static func intersect(
        _ first: Circle2,
        _ second: Circle2,
        tolerance: Double = geometryEpsilon
    ) -> [Point2] {
        let centerDistance = first.center.distance(to: second.center)
        guard centerDistance > tolerance else {
            return []
        }

        guard centerDistance <= first.radius + second.radius + tolerance else {
            return []
        }

        guard centerDistance >= abs(first.radius - second.radius) - tolerance else {
            return []
        }

        let a = ((first.radius * first.radius) - (second.radius * second.radius) + (centerDistance * centerDistance)) / (2 * centerDistance)
        let hSquared = (first.radius * first.radius) - (a * a)

        guard hSquared >= -tolerance else {
            return []
        }

        let direction = (second.center - first.center) / centerDistance
        let midpoint = first.center + (direction * a)

        if abs(hSquared) <= tolerance {
            return [midpoint]
        }

        let h = sqrt(max(0, hSquared))
        let perpendicular = direction.perpendicular
        let pointA = midpoint + (perpendicular * h)
        let pointB = midpoint + (perpendicular * -h)
        return [pointA, pointB].sorted { lhs, rhs in
            if lhs.x == rhs.x {
                return lhs.y < rhs.y
            }

            return lhs.x < rhs.x
        }
    }
}
