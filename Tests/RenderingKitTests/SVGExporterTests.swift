import Testing
@testable import RenderingKit
import ConstructionKit

@Test("svg exporter emits an svg document for the active construction state")
func svgExporter() throws {
    let result = try PatternLibrary.sixPointHexagram().build()
    let svg = SVGExporter.export(
        result: result,
        step: result.steps.count,
        showsGuides: false,
        showsAnnotations: true,
        theme: .obsidian
    )

    #expect(svg.contains("<svg"))
    #expect(svg.contains("final.outer-hexagon"))
    #expect(svg.contains("<polygon"))
    #expect(svg.contains("#d9b05a"))
    #expect(svg.contains("<text"))
}
