import Foundation

public enum GeometricConstraint: Hashable, Sendable {
    case coincident(Point2, Point2, tolerance: Double)
    case equalDistance(anchor: Point2, first: Point2, second: Point2, tolerance: Double)
    case onCircle(point: Point2, circle: Circle2, tolerance: Double)
    case perpendicular(Line2, Line2, tolerance: Double)
}

public struct ConstraintEvaluation: Hashable, Sendable {
    public var constraint: GeometricConstraint
    public var isSatisfied: Bool
    public var error: Double

    public init(constraint: GeometricConstraint, isSatisfied: Bool, error: Double) {
        self.constraint = constraint
        self.isSatisfied = isSatisfied
        self.error = error
    }
}

public enum ConstraintValidator {
    public static func evaluate(_ constraint: GeometricConstraint) -> ConstraintEvaluation {
        switch constraint {
        case .coincident(let lhs, let rhs, let tolerance):
            let error = lhs.distance(to: rhs)
            return ConstraintEvaluation(
                constraint: constraint,
                isSatisfied: error <= tolerance,
                error: error
            )

        case .equalDistance(let anchor, let first, let second, let tolerance):
            let error = abs(anchor.distance(to: first) - anchor.distance(to: second))
            return ConstraintEvaluation(
                constraint: constraint,
                isSatisfied: error <= tolerance,
                error: error
            )

        case .onCircle(let point, let circle, let tolerance):
            let error = abs(point.distance(to: circle.center) - circle.radius)
            return ConstraintEvaluation(
                constraint: constraint,
                isSatisfied: error <= tolerance,
                error: error
            )

        case .perpendicular(let first, let second, let tolerance):
            let firstUnit = first.direction.normalized() ?? .zero
            let secondUnit = second.direction.normalized() ?? .zero
            let error = abs(firstUnit.dot(secondUnit))
            return ConstraintEvaluation(
                constraint: constraint,
                isSatisfied: error <= tolerance,
                error: error
            )
        }
    }
}
