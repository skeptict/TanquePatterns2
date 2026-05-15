import Foundation

public enum PatternDefinition: String, CaseIterable, Codable, Identifiable, Sendable {
    case eightPointStar = "eight-point-star"
    case sixPointHexagram = "six-point-hexagram"
    case tenfoldRosette = "tenfold-rosette"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .eightPointStar:
            "Eightfold Star Laboratory"
        case .sixPointHexagram:
            "Hexagram Construction Laboratory"
        case .tenfoldRosette:
            "Tenfold Rosette Laboratory"
        }
    }

    public var summary: String {
        switch self {
        case .eightPointStar:
            "An eightfold construction built from a governing circle, radial divisions, intersecting squares, and a derived star outline."
        case .sixPointHexagram:
            "A sixfold construction built from a governing circle, a regular hexagon, paired equilateral triangles, and a derived inner hexagon."
        case .tenfoldRosette:
            "A tenfold construction built from a governing circle, a regular decagon, a decagram, and two intersection-derived inner rings."
        }
    }

    public var symmetryLabel: String {
        switch self {
        case .eightPointStar:
            "8-FOLD"
        case .sixPointHexagram:
            "6-FOLD"
        case .tenfoldRosette:
            "10-FOLD"
        }
    }

    public var exportSlug: String {
        rawValue
    }

    public var note: String {
        switch self {
        case .eightPointStar:
            "Square-on-square star derived from the circle and its eight radial stations."
        case .sixPointHexagram:
            "Hexagonal star derived from a regular hexagon and two alternating triangles."
        case .tenfoldRosette:
            "Decagon-based rosette with a decagram and two intersection-derived inner rings."
        }
    }

    public func makeSequence(radius: Double = 1.0) -> ConstructionSequence {
        switch self {
        case .eightPointStar:
            PatternLibrary.eightPointStar(radius: radius)
        case .sixPointHexagram:
            PatternLibrary.sixPointHexagram(radius: radius)
        case .tenfoldRosette:
            PatternLibrary.tenfoldRosette(radius: radius)
        }
    }
}
