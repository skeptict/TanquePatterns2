import Foundation
import CoreGraphics
import ConstructionKit
import GeometryKernel

public struct SVGExportConfiguration: Hashable, Sendable {
    public var width: Int
    public var height: Int
    public var includesBackground: Bool

    public init(width: Int = 2200, height: Int = 1600, includesBackground: Bool = true) {
        self.width = width
        self.height = height
        self.includesBackground = includesBackground
    }
}

public enum SVGExporter {
    public static func export(
        result: ConstructionResult,
        step: Int,
        showsGuides: Bool,
        showsAnnotations: Bool = false,
        theme: TanqueTheme = .obsidian,
        configuration: SVGExportConfiguration = SVGExportConfiguration()
    ) -> String {
        let size = CGSize(width: configuration.width, height: configuration.height)
        let transform = ViewportTransform(
            bounds: result.bounds,
            size: size,
            zoom: 1,
            pan: .zero
        )

        var lines: [String] = [
            #"<?xml version="1.0" encoding="UTF-8"?>"#,
            #"<svg xmlns="http://www.w3.org/2000/svg" width="\#(configuration.width)" height="\#(configuration.height)" viewBox="0 0 \#(configuration.width) \#(configuration.height)" fill="none">"#,
            "  <title>\(escape(result.title))</title>",
            "  <desc>\(escape(result.summary))</desc>"
        ]

        if configuration.includesBackground {
            lines.append(#"  <rect width="100%" height="100%" fill="\#(theme.backgroundHex)"/>"#)
        }

        for entity in result.visibleEntities(at: step, showsGuides: showsGuides, showsAnnotations: showsAnnotations) {
            lines.append(contentsOf: entityLines(entity, transform: transform, theme: theme))
        }

        if showsAnnotations {
            for annotation in result.visibleAnnotations(at: step) {
                lines.append(contentsOf: annotationLines(annotation, transform: transform, theme: theme))
            }
        }

        lines.append("</svg>")
        return lines.joined(separator: "\n")
    }

    private static func entityLines(
        _ entity: RenderableEntity,
        transform: ViewportTransform,
        theme: TanqueTheme
    ) -> [String] {
        let style = styleAttributes(for: entity, theme: theme)
        let id = escape(entity.id)

        switch entity.element {
        case .point(let point):
            let origin = transform.point(point)
            let radius = max(entity.style.pointSize / 2, 1)
            return [
                #"  <circle id="\#(id)" cx="\#(svg(origin.x))" cy="\#(svg(origin.y))" r="\#(svg(radius))" \#(style)/>"#
            ]

        case .lineSegment(let segment):
            let start = transform.point(segment.start)
            let end = transform.point(segment.end)
            return [
                #"  <line id="\#(id)" x1="\#(svg(start.x))" y1="\#(svg(start.y))" x2="\#(svg(end.x))" y2="\#(svg(end.y))" \#(style)/>"#
            ]

        case .circle(let circle):
            let center = transform.point(circle.center)
            let radius = transform.length(circle.radius)
            return [
                #"  <circle id="\#(id)" cx="\#(svg(center.x))" cy="\#(svg(center.y))" r="\#(svg(radius))" \#(style)/>"#
            ]

        case .polygon(let polygon):
            return [
                #"  <polygon id="\#(id)" points="\#(pointsString(polygon.vertices, transform: transform))" \#(style)/>"#
            ]

        case .polyline(let points, let closed):
            if closed {
                return [
                    #"  <polygon id="\#(id)" points="\#(pointsString(points, transform: transform))" \#(style)/>"#
                ]
            }

            return [
                #"  <polyline id="\#(id)" points="\#(pointsString(points, transform: transform))" \#(style)/>"#
            ]

        case .label(let text, let anchor):
            let point = transform.point(anchor)
            let color = theme.svgColor(for: entity.style.color)
            return [
                #"  <text id="\#(id)" x="\#(svg(point.x))" y="\#(svg(point.y))" font-family="SFMono-Regular, Menlo, monospace" font-size="12" fill="\#(color)" fill-opacity="\#(svg(entity.style.opacity))">\#(escape(text))</text>"#
            ]
        }
    }

    private static func annotationLines(
        _ annotation: ConstructionAnnotation,
        transform: ViewportTransform,
        theme: TanqueTheme
    ) -> [String] {
        let anchor = transform.point(annotation.anchor)
        let color = theme.svgColor(for: annotation.color)
        var lines: [String] = []

        if let leaderTarget = annotation.leaderTarget {
            let target = transform.point(leaderTarget)
            lines.append(
                #"  <line x1="\#(svg(anchor.x))" y1="\#(svg(anchor.y))" x2="\#(svg(target.x))" y2="\#(svg(target.y))" stroke="\#(color)" stroke-width="1.1" stroke-opacity="0.75" stroke-dasharray="3,4"/>"#
            )
        }

        lines.append(
            #"  <text x="\#(svg(anchor.x))" y="\#(svg(anchor.y))" text-anchor="middle" dominant-baseline="middle" font-family="SFMono-Regular, Menlo, monospace" font-size="11" fill="\#(color)" fill-opacity="0.92">\#(escape(annotation.text))</text>"#
        )
        return lines
    }

    private static func styleAttributes(for entity: RenderableEntity, theme: TanqueTheme) -> String {
        let stroke = theme.svgColor(for: entity.style.color)
        let fill: String
        let fillOpacity: Double

        switch entity.element {
        case .point:
            fill = stroke
            fillOpacity = max(entity.style.fillOpacity, 0.92)
        case .polygon, .polyline(_, true):
            fill = entity.style.fillOpacity > 0 ? stroke : "none"
            fillOpacity = entity.style.fillOpacity
        default:
            fill = "none"
            fillOpacity = 0
        }

        var attributes = [
            #"stroke="\#(stroke)""#,
            #"stroke-width="\#(svg(entity.style.lineWidth))""#,
            #"stroke-opacity="\#(svg(entity.style.opacity))""#,
            #"stroke-linecap="round""#,
            #"stroke-linejoin="round""#,
            #"fill="\#(fill)""#,
            #"fill-opacity="\#(svg(fillOpacity))""#
        ]

        if !entity.style.dashPattern.isEmpty {
            let dash = entity.style.dashPattern.map(svg).joined(separator: ",")
            attributes.append(#"stroke-dasharray="\#(dash)""#)
        }

        return attributes.joined(separator: " ")
    }

    private static func pointsString(_ points: [Point2], transform: ViewportTransform) -> String {
        points
            .map { point in
                let transformed = transform.point(point)
                return "\(svg(transformed.x)),\(svg(transformed.y))"
            }
            .joined(separator: " ")
    }

    private static func escape(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private static func svg(_ value: CGFloat) -> String {
        svg(Double(value))
    }

    private static func svg(_ value: Double) -> String {
        String(format: "%.3f", value)
    }
}
