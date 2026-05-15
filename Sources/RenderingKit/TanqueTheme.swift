import SwiftUI
import ConstructionKit

public struct TanqueTheme {
    public var background = Color(red: 0.04, green: 0.04, blue: 0.05)
    public var canvasGlow = Color(red: 0.17, green: 0.14, blue: 0.08)
    public var panel = Color(red: 0.08, green: 0.08, blue: 0.09)
    public var chrome = Color(red: 0.11, green: 0.11, blue: 0.12)
    public var border = Color.white.opacity(0.08)
    public var gold = Color(red: 0.85, green: 0.69, blue: 0.35)
    public var mutedGold = Color(red: 0.61, green: 0.51, blue: 0.28)
    public var ember = Color(red: 0.97, green: 0.61, blue: 0.29)
    public var graphite = Color(red: 0.18, green: 0.18, blue: 0.19)
    public var frost = Color(red: 0.89, green: 0.87, blue: 0.81)

    public init() {}

    public static var obsidian: TanqueTheme {
        TanqueTheme()
    }

    public var backgroundHex: String { "#0a0a0d" }
    public var canvasGlowHex: String { "#2b2414" }
    public var panelHex: String { "#141416" }
    public var chromeHex: String { "#1c1c1f" }
    public var borderHex: String { "#ffffff" }
    public var goldHex: String { "#d9b05a" }
    public var mutedGoldHex: String { "#9c8247" }
    public var emberHex: String { "#f79b4a" }
    public var graphiteHex: String { "#2e2e30" }
    public var frostHex: String { "#e3ddd1" }

    public func color(for token: RenderColorToken, highlighted: Bool = false) -> Color {
        switch token {
        case .gold:
            highlighted ? ember : gold
        case .mutedGold:
            highlighted ? gold : mutedGold
        case .ember:
            ember
        case .graphite:
            graphite
        case .frost:
            frost
        }
    }

    public func svgColor(for token: RenderColorToken, highlighted: Bool = false) -> String {
        switch token {
        case .gold:
            highlighted ? emberHex : goldHex
        case .mutedGold:
            highlighted ? goldHex : mutedGoldHex
        case .ember:
            emberHex
        case .graphite:
            graphiteHex
        case .frost:
            frostHex
        }
    }
}
