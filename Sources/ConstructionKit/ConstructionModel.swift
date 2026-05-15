import Foundation
import GeometryKernel

public enum ConstructionLayerRole: String, CaseIterable, Sendable, Hashable {
    case guide
    case emphasis
    case finalPattern
    case annotation
}

public enum RenderColorToken: String, Sendable, Hashable {
    case gold
    case mutedGold
    case ember
    case graphite
    case frost
}

public struct RenderStyle: Hashable, Sendable {
    public var lineWidth: Double
    public var opacity: Double
    public var dashPattern: [Double]
    public var fillOpacity: Double
    public var pointSize: Double
    public var color: RenderColorToken

    public init(
        lineWidth: Double,
        opacity: Double = 1,
        dashPattern: [Double] = [],
        fillOpacity: Double = 0,
        pointSize: Double = 6,
        color: RenderColorToken
    ) {
        self.lineWidth = lineWidth
        self.opacity = opacity
        self.dashPattern = dashPattern
        self.fillOpacity = fillOpacity
        self.pointSize = pointSize
        self.color = color
    }
}

public enum GeometryElement: Hashable, Sendable {
    case point(Point2)
    case lineSegment(LineSegment2)
    case circle(Circle2)
    case polygon(Polygon2)
    case polyline([Point2], closed: Bool)
    case label(String, anchor: Point2)
}

public struct RenderableEntity: Identifiable, Hashable, Sendable {
    public var id: String
    public var role: ConstructionLayerRole
    public var style: RenderStyle
    public var element: GeometryElement
    public var minimumVisibleStep: Int
    public var maximumVisibleStep: Int?

    public init(
        id: String,
        role: ConstructionLayerRole,
        style: RenderStyle,
        element: GeometryElement,
        minimumVisibleStep: Int,
        maximumVisibleStep: Int? = nil
    ) {
        self.id = id
        self.role = role
        self.style = style
        self.element = element
        self.minimumVisibleStep = minimumVisibleStep
        self.maximumVisibleStep = maximumVisibleStep
    }

    public func isVisible(at step: Int) -> Bool {
        guard step >= minimumVisibleStep else {
            return false
        }

        guard let maximumVisibleStep else {
            return true
        }

        return step <= maximumVisibleStep
    }
}

public struct ConstructionStepRecord: Identifiable, Hashable, Sendable {
    public var index: Int
    public var title: String
    public var detail: String
    public var revealedEntityIDs: [String]
    public var focusEntityIDs: [String]
    public var hiddenEntityIDs: [String]
    public var instructionalOverlay: String?

    public var id: Int { index }

    public init(
        index: Int,
        title: String,
        detail: String,
        revealedEntityIDs: [String],
        focusEntityIDs: [String],
        hiddenEntityIDs: [String] = [],
        instructionalOverlay: String? = nil
    ) {
        self.index = index
        self.title = title
        self.detail = detail
        self.revealedEntityIDs = revealedEntityIDs
        self.focusEntityIDs = focusEntityIDs
        self.hiddenEntityIDs = hiddenEntityIDs
        self.instructionalOverlay = instructionalOverlay
    }
}

public struct ConstructionAnnotation: Identifiable, Hashable, Sendable {
    public var id: String
    public var text: String
    public var anchor: Point2
    public var leaderTarget: Point2?
    public var color: RenderColorToken
    public var minimumVisibleStep: Int
    public var maximumVisibleStep: Int?

    public init(
        id: String,
        text: String,
        anchor: Point2,
        leaderTarget: Point2? = nil,
        color: RenderColorToken = .frost,
        minimumVisibleStep: Int,
        maximumVisibleStep: Int? = nil
    ) {
        self.id = id
        self.text = text
        self.anchor = anchor
        self.leaderTarget = leaderTarget
        self.color = color
        self.minimumVisibleStep = minimumVisibleStep
        self.maximumVisibleStep = maximumVisibleStep
    }

    public func isVisible(at step: Int) -> Bool {
        guard step >= minimumVisibleStep else {
            return false
        }

        guard let maximumVisibleStep else {
            return true
        }

        return step <= maximumVisibleStep
    }
}

public struct ConstructionResult: Sendable {
    public var title: String
    public var summary: String
    public var steps: [ConstructionStepRecord]
    public var entities: [RenderableEntity]
    public var bounds: Bounds2
    public var snapTargets: [SnapTarget]
    public var annotations: [ConstructionAnnotation]

    public init(
        title: String,
        summary: String,
        steps: [ConstructionStepRecord],
        entities: [RenderableEntity],
        bounds: Bounds2,
        snapTargets: [SnapTarget],
        annotations: [ConstructionAnnotation] = []
    ) {
        self.title = title
        self.summary = summary
        self.steps = steps
        self.entities = entities
        self.bounds = bounds
        self.snapTargets = snapTargets
        self.annotations = annotations
    }

    public func step(at index: Int) -> ConstructionStepRecord? {
        steps.first { $0.index == index }
    }

    public func visibleEntities(at step: Int, showsGuides: Bool, showsAnnotations: Bool = true) -> [RenderableEntity] {
        entities
            .filter { entity in
                entity.isVisible(at: step)
                    && (showsGuides || entity.role != .guide)
                    && (showsAnnotations || entity.role != .annotation)
            }
            .sorted { lhs, rhs in
                layerIndex(for: lhs.role) < layerIndex(for: rhs.role)
            }
    }

    public func visibleAnnotations(at step: Int) -> [ConstructionAnnotation] {
        annotations.filter { $0.isVisible(at: step) }
    }

    private func layerIndex(for role: ConstructionLayerRole) -> Int {
        switch role {
        case .guide:
            0
        case .emphasis:
            1
        case .finalPattern:
            2
        case .annotation:
            3
        }
    }
}

public enum ConstructionStyles {
    public static let guide = RenderStyle(
        lineWidth: 0.9,
        opacity: 0.35,
        dashPattern: [7, 5],
        color: .mutedGold
    )

    public static let axis = RenderStyle(
        lineWidth: 1.0,
        opacity: 0.55,
        dashPattern: [2, 6],
        color: .mutedGold
    )

    public static let highlight = RenderStyle(
        lineWidth: 1.35,
        opacity: 0.95,
        color: .gold
    )

    public static let finalPattern = RenderStyle(
        lineWidth: 1.6,
        opacity: 1,
        color: .gold
    )

    public static let accent = RenderStyle(
        lineWidth: 1.85,
        opacity: 1,
        color: .ember
    )

    public static let controlPoint = RenderStyle(
        lineWidth: 1,
        opacity: 0.65,
        fillOpacity: 1,
        pointSize: 5,
        color: .frost
    )

    public static let annotation = RenderStyle(
        lineWidth: 1,
        opacity: 0.9,
        color: .frost
    )
}
