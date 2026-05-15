import Foundation
import GeometryKernel

public enum ConstructionError: Error, CustomStringConvertible, Sendable {
    case missingReference(String)
    case invalidState(String)
    case intersectionFailure(String)

    public var description: String {
        switch self {
        case .missingReference(let name):
            "Missing geometric reference: \(name)"
        case .invalidState(let message):
            "Invalid construction state: \(message)"
        case .intersectionFailure(let message):
            "Failed to derive construction intersection: \(message)"
        }
    }
}

public struct OperationOutcome: Sendable {
    public var revealedEntityIDs: [String]
    public var focusEntityIDs: [String]
    public var hiddenEntityIDs: [String]
    public var instructionalOverlay: String?

    public init(
        revealedEntityIDs: [String],
        focusEntityIDs: [String]? = nil,
        hiddenEntityIDs: [String] = [],
        instructionalOverlay: String? = nil
    ) {
        self.revealedEntityIDs = revealedEntityIDs
        self.focusEntityIDs = focusEntityIDs ?? revealedEntityIDs
        self.hiddenEntityIDs = hiddenEntityIDs
        self.instructionalOverlay = instructionalOverlay
    }
}

public struct ConstructionOperation: Sendable {
    public var title: String
    public var detail: String
    private let implementation: @Sendable (inout ConstructionState) throws -> OperationOutcome

    public init(
        title: String,
        detail: String,
        implementation: @escaping @Sendable (inout ConstructionState) throws -> OperationOutcome
    ) {
        self.title = title
        self.detail = detail
        self.implementation = implementation
    }

    public func apply(to state: inout ConstructionState) throws -> OperationOutcome {
        try implementation(&state)
    }
}

public struct ConstructionSequence: Sendable {
    public var title: String
    public var summary: String
    public var operations: [ConstructionOperation]

    public init(title: String, summary: String, operations: [ConstructionOperation]) {
        self.title = title
        self.summary = summary
        self.operations = operations
    }

    public func build() throws -> ConstructionResult {
        var state = ConstructionState()
        var steps: [ConstructionStepRecord] = []

        for (offset, operation) in operations.enumerated() {
            let stepIndex = offset + 1
            state.currentStep = stepIndex
            let outcome = try operation.apply(to: &state)
            steps.append(
                ConstructionStepRecord(
                    index: stepIndex,
                    title: operation.title,
                    detail: operation.detail,
                    revealedEntityIDs: outcome.revealedEntityIDs,
                    focusEntityIDs: outcome.focusEntityIDs,
                    hiddenEntityIDs: outcome.hiddenEntityIDs,
                    instructionalOverlay: outcome.instructionalOverlay
                )
            )
        }

        return ConstructionResult(
            title: title,
            summary: summary,
            steps: steps,
            entities: state.entities,
            bounds: state.drawingBounds,
            snapTargets: state.snapTargets,
            annotations: state.annotations
        )
    }
}

public struct ConstructionState: Sendable {
    public fileprivate(set) var currentStep = 0
    public fileprivate(set) var points: [String: Point2] = [:]
    public fileprivate(set) var lines: [String: Line2] = [:]
    public fileprivate(set) var circles: [String: Circle2] = [:]
    public fileprivate(set) var polygons: [String: Polygon2] = [:]
    public fileprivate(set) var entities: [RenderableEntity] = []
    public fileprivate(set) var snapTargets: [SnapTarget] = []
    public fileprivate(set) var annotations: [ConstructionAnnotation] = []

    private var entityIndexByID: [String: Int] = [:]

    public init() {}

    public var drawingBounds: Bounds2 {
        let allBounds = entities.compactMap(\.element.bounds)
        guard let first = allBounds.first else {
            return Bounds2(minX: -1, minY: -1, maxX: 1, maxY: 1)
        }

        let union = allBounds.dropFirst().reduce(first) { partialResult, bounds in
            partialResult.union(bounds)
        }

        let padding = max(union.largestDimension * 0.1, 0.25)
        return union.inset(by: padding)
    }

    public mutating func store(point: Point2, named name: String, registerForSnapping: Bool = true) {
        points[name] = point
        if registerForSnapping {
            snapTargets.append(SnapTarget(id: name, point: point))
        }
    }

    public mutating func store(line: Line2, named name: String) {
        lines[name] = line
    }

    public mutating func store(circle: Circle2, named name: String) {
        circles[name] = circle
    }

    public mutating func store(polygon: Polygon2, named name: String) {
        polygons[name] = polygon
    }

    public func point(named name: String) throws -> Point2 {
        guard let point = points[name] else {
            throw ConstructionError.missingReference(name)
        }

        return point
    }

    public func line(named name: String) throws -> Line2 {
        guard let line = lines[name] else {
            throw ConstructionError.missingReference(name)
        }

        return line
    }

    public func circle(named name: String) throws -> Circle2 {
        guard let circle = circles[name] else {
            throw ConstructionError.missingReference(name)
        }

        return circle
    }

    public func polygon(named name: String) throws -> Polygon2 {
        guard let polygon = polygons[name] else {
            throw ConstructionError.missingReference(name)
        }

        return polygon
    }

    @discardableResult
    public mutating func addEntity(
        id: String,
        role: ConstructionLayerRole,
        style: RenderStyle,
        element: GeometryElement,
        minimumVisibleStep: Int? = nil,
        maximumVisibleStep: Int? = nil
    ) -> String {
        let entity = RenderableEntity(
            id: id,
            role: role,
            style: style,
            element: element,
            minimumVisibleStep: minimumVisibleStep ?? currentStep,
            maximumVisibleStep: maximumVisibleStep
        )

        entityIndexByID[id] = entities.count
        entities.append(entity)
        return id
    }

    public mutating func setMaximumVisibleStep(_ maximumVisibleStep: Int?, forEntityIDs ids: [String]) {
        for id in ids {
            guard let index = entityIndexByID[id] else {
                continue
            }

            entities[index].maximumVisibleStep = maximumVisibleStep
        }
    }

    @discardableResult
    public mutating func addAnnotation(
        id: String,
        text: String,
        anchor: Point2,
        leaderTarget: Point2? = nil,
        color: RenderColorToken = .frost,
        minimumVisibleStep: Int? = nil,
        maximumVisibleStep: Int? = nil
    ) -> String {
        annotations.append(
            ConstructionAnnotation(
                id: id,
                text: text,
                anchor: anchor,
                leaderTarget: leaderTarget,
                color: color,
                minimumVisibleStep: minimumVisibleStep ?? currentStep,
                maximumVisibleStep: maximumVisibleStep ?? currentStep
            )
        )
        return id
    }
}

private extension GeometryElement {
    var bounds: Bounds2? {
        switch self {
        case .point(let point):
            return Bounds2(points: [point])
        case .lineSegment(let segment):
            return segment.bounds
        case .circle(let circle):
            return circle.bounds
        case .polygon(let polygon):
            return polygon.bounds
        case .polyline(let points, _):
            return points.isEmpty ? nil : Bounds2(points: points)
        case .label(_, let anchor):
            return Bounds2(points: [anchor])
        }
    }
}
