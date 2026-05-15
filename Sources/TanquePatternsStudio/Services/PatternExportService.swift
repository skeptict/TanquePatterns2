import SwiftUI
import AppKit
import UniformTypeIdentifiers
import ConstructionKit
import RenderingKit

@MainActor
final class PatternExportService {
    enum ExportError: LocalizedError {
        case renderFailed
        case encodingFailed
        case svgEncodingFailed

        var errorDescription: String? {
            switch self {
            case .renderFailed:
                "The pattern image could not be rendered."
            case .encodingFailed:
                "The rendered image could not be encoded as PNG."
            case .svgEncodingFailed:
                "The pattern could not be encoded as SVG."
            }
        }
    }

    func exportPNG(
        result: ConstructionResult,
        pattern: PatternDefinition,
        step: Int,
        showsGuides: Bool,
        showsAnnotations: Bool,
        theme: TanqueTheme
    ) async throws {
        guard let url = saveURL(
            title: "Export Pattern PNG",
            suggestedName: "\(pattern.exportSlug)-step-\(step).png",
            contentType: .png
        ) else {
            return
        }

        let size = CGSize(width: 2200, height: 1600)
        let content = PatternCanvas(
            result: result,
            currentStep: step,
            highlightedEntityIDs: [],
            showsGuides: showsGuides,
            showsAnnotations: showsAnnotations,
            zoom: 1,
            pan: .zero,
            theme: theme
        )
        .frame(width: size.width, height: size.height)

        let renderer = ImageRenderer(content: content)
        renderer.scale = 2

        guard let image = renderer.nsImage else {
            throw ExportError.renderFailed
        }

        guard
            let tiffData = image.tiffRepresentation,
            let representation = NSBitmapImageRep(data: tiffData),
            let pngData = representation.representation(using: .png, properties: [:])
        else {
            throw ExportError.encodingFailed
        }

        try pngData.write(to: url)
    }

    func exportSVG(
        result: ConstructionResult,
        pattern: PatternDefinition,
        step: Int,
        showsGuides: Bool,
        showsAnnotations: Bool,
        theme: TanqueTheme
    ) async throws {
        guard let url = saveURL(
            title: "Export Pattern SVG",
            suggestedName: "\(pattern.exportSlug)-step-\(step).svg",
            contentType: .svg
        ) else {
            return
        }

        let document = SVGExporter.export(
            result: result,
            step: step,
            showsGuides: showsGuides,
            showsAnnotations: showsAnnotations,
            theme: theme
        )

        guard let data = document.data(using: .utf8) else {
            throw ExportError.svgEncodingFailed
        }

        try data.write(to: url)
    }

    private func saveURL(
        title: String,
        suggestedName: String,
        contentType: UTType
    ) -> URL? {
        let panel = NSSavePanel()
        panel.title = title
        panel.nameFieldStringValue = suggestedName
        panel.allowedContentTypes = [contentType]

        guard panel.runModal() == .OK else {
            return nil
        }

        return panel.url
    }
}
