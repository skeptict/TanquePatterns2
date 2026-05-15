import Foundation
import ConstructionKit

struct PatternStudioSession: Codable, Equatable, Sendable {
    var version = 2
    // Optional so old sessions (missing these keys) decode cleanly via auto-synthesis
    var mode: StudioMode? = .parametric
    var repeatUnit: RepeatUnitType? = .square
    var contactAngle: Double? = ParametricPatternEngine.defaultContactAngle
    var selectedPattern: PatternDefinition
    var currentStep: Int?
    var showsGuides: Bool
    var showsAnnotations: Bool
    var zoomScale: Double
    var panX: Double
    var panY: Double
}
