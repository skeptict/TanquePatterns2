import Foundation

public struct SnapTarget: Hashable, Sendable, Identifiable {
    public var id: String
    public var point: Point2
    public var priority: Int

    public init(id: String, point: Point2, priority: Int = 0) {
        self.id = id
        self.point = point
        self.priority = priority
    }
}

public struct SnapResult: Hashable, Sendable {
    public var target: SnapTarget
    public var distance: Double

    public init(target: SnapTarget, distance: Double) {
        self.target = target
        self.distance = distance
    }
}

public enum SnapResolver {
    public static func nearest(
        to point: Point2,
        within tolerance: Double,
        targets: [SnapTarget]
    ) -> SnapResult? {
        let candidates = targets.compactMap { target -> SnapResult? in
            let distance = point.distance(to: target.point)
            guard distance <= tolerance else {
                return nil
            }

            return SnapResult(target: target, distance: distance)
        }

        return candidates.min { lhs, rhs in
            if lhs.distance == rhs.distance {
                return lhs.target.priority > rhs.target.priority
            }

            return lhs.distance < rhs.distance
        }
    }
}
