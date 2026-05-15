import SwiftUI
import GeometryKernel
import ConstructionKit

public struct PatternCanvas: View {
    public var result: ConstructionResult
    public var currentStep: Int
    public var highlightedEntityIDs: Set<String>
    public var showsGuides: Bool
    public var showsAnnotations: Bool
    public var zoom: Double
    public var pan: CGSize
    public var theme: TanqueTheme

    public init(
        result: ConstructionResult,
        currentStep: Int,
        highlightedEntityIDs: Set<String> = [],
        showsGuides: Bool = true,
        showsAnnotations: Bool = true,
        zoom: Double = 1,
        pan: CGSize = .zero,
        theme: TanqueTheme = .obsidian
    ) {
        self.result = result
        self.currentStep = currentStep
        self.highlightedEntityIDs = highlightedEntityIDs
        self.showsGuides = showsGuides
        self.showsAnnotations = showsAnnotations
        self.zoom = zoom
        self.pan = pan
        self.theme = theme
    }

    public var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let transform = ViewportTransform(
                bounds: result.bounds,
                size: size,
                zoom: zoom,
                pan: pan
            )

            ZStack(alignment: .topLeading) {
                LinearGradient(
                    colors: [
                        theme.background,
                        theme.background,
                        theme.canvasGlow.opacity(0.7)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Canvas { context, canvasSize in
                    drawBackdrop(in: &context, size: canvasSize)

                    let visibleEntities = result.visibleEntities(
                        at: currentStep,
                        showsGuides: showsGuides,
                        showsAnnotations: showsAnnotations
                    )

                    for entity in visibleEntities {
                        draw(entity: entity, in: &context, transform: transform)
                    }

                    if showsAnnotations {
                        for annotation in result.visibleAnnotations(at: currentStep) {
                            draw(annotation: annotation, in: &context, transform: transform)
                        }
                    }
                }

                if showsAnnotations, let overlay = result.step(at: currentStep)?.instructionalOverlay {
                    annotationView(overlay)
                        .padding(20)
                }
            }
        }
    }

    private func drawBackdrop(in context: inout GraphicsContext, size: CGSize) {
        let frame = Path(CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1))
        context.stroke(frame, with: .color(theme.border), lineWidth: 1)

        let crosshair = Path { path in
            path.move(to: CGPoint(x: size.width / 2, y: 0))
            path.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            path.move(to: CGPoint(x: 0, y: size.height / 2))
            path.addLine(to: CGPoint(x: size.width, y: size.height / 2))
        }

        context.stroke(
            crosshair,
            with: .color(theme.graphite.opacity(0.7)),
            style: StrokeStyle(lineWidth: 0.75, dash: [2, 8])
        )
    }

    private func draw(
        entity: RenderableEntity,
        in context: inout GraphicsContext,
        transform: ViewportTransform
    ) {
        let isHighlighted = highlightedEntityIDs.contains(entity.id)
        let color = theme.color(for: entity.style.color, highlighted: isHighlighted)
            .opacity(opacity(for: entity, highlighted: isHighlighted))
        let strokeStyle = StrokeStyle(
            lineWidth: entity.style.lineWidth + (isHighlighted ? 0.55 : 0),
            lineCap: .round,
            lineJoin: .round,
            dash: entity.style.dashPattern.map { CGFloat($0) }
        )

        switch entity.element {
        case .point(let point):
            let center = transform.point(point)
            let diameter = entity.style.pointSize + (isHighlighted ? 2 : 0)
            let rect = CGRect(
                x: center.x - diameter / 2,
                y: center.y - diameter / 2,
                width: diameter,
                height: diameter
            )
            let path = Path(ellipseIn: rect)
            context.fill(path, with: .color(color.opacity(max(entity.style.fillOpacity, 0.85))))
            context.stroke(path, with: .color(color), style: strokeStyle)

        case .lineSegment(let segment):
            context.stroke(path(for: segment, transform: transform), with: .color(color), style: strokeStyle)

        case .circle(let circle):
            let center = transform.point(circle.center)
            let radius = transform.length(circle.radius)
            let rect = CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            let path = Path(ellipseIn: rect)
            context.stroke(path, with: .color(color), style: strokeStyle)

        case .polygon(let polygon):
            drawPolyline(
                points: polygon.vertices,
                closed: true,
                style: entity.style,
                color: color,
                strokeStyle: strokeStyle,
                in: &context,
                transform: transform
            )

        case .polyline(let points, let closed):
            drawPolyline(
                points: points,
                closed: closed,
                style: entity.style,
                color: color,
                strokeStyle: strokeStyle,
                in: &context,
                transform: transform
            )

        case .label(let text, let anchor):
            var resolved = context.resolve(Text(text)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(color))
            resolved.shading = .color(color)
            context.draw(resolved, at: transform.point(anchor), anchor: .topLeading)
        }
    }

    private func drawPolyline(
        points: [Point2],
        closed: Bool,
        style: RenderStyle,
        color: Color,
        strokeStyle: StrokeStyle,
        in context: inout GraphicsContext,
        transform: ViewportTransform
    ) {
        let path = Path { path in
            guard let first = points.first else {
                return
            }

            path.move(to: transform.point(first))

            for point in points.dropFirst() {
                path.addLine(to: transform.point(point))
            }

            if closed {
                path.closeSubpath()
            }
        }

        if closed, style.fillOpacity > 0 {
            context.fill(path, with: .color(color.opacity(style.fillOpacity)))
        }

        context.stroke(path, with: .color(color), style: strokeStyle)
    }

    private func path(for segment: LineSegment2, transform: ViewportTransform) -> Path {
        Path { path in
            path.move(to: transform.point(segment.start))
            path.addLine(to: transform.point(segment.end))
        }
    }

    private func opacity(for entity: RenderableEntity, highlighted: Bool) -> Double {
        switch entity.role {
        case .guide:
            highlighted ? 0.88 : entity.style.opacity
        case .emphasis:
            highlighted ? 1 : entity.style.opacity
        case .finalPattern:
            highlighted ? 1 : entity.style.opacity
        case .annotation:
            1
        }
    }

    private func draw(
        annotation: ConstructionAnnotation,
        in context: inout GraphicsContext,
        transform: ViewportTransform
    ) {
        let anchor = transform.point(annotation.anchor)
        let textColor = theme.color(for: annotation.color).opacity(0.92)

        if let leaderTarget = annotation.leaderTarget {
            let leaderPath = Path { path in
                path.move(to: anchor)
                path.addLine(to: transform.point(leaderTarget))
            }
            context.stroke(
                leaderPath,
                with: .color(textColor.opacity(0.75)),
                style: StrokeStyle(lineWidth: 1.1, lineCap: .round, dash: [3, 4])
            )
        }

        var resolved = context.resolve(
            Text(annotation.text)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(textColor)
        )
        resolved.shading = .color(textColor)

        let measured = resolved.measure(in: CGSize(width: 240, height: CGFloat.greatestFiniteMagnitude))
        let bubbleSize = CGSize(width: measured.width + 20, height: measured.height + 16)
        let bubbleRect = CGRect(
            x: anchor.x - bubbleSize.width / 2,
            y: anchor.y - bubbleSize.height / 2,
            width: bubbleSize.width,
            height: bubbleSize.height
        )
        let bubblePath = Path(
            roundedRect: bubbleRect,
            cornerRadius: 10
        )

        context.fill(bubblePath, with: .color(theme.panel.opacity(0.88)))
        context.stroke(bubblePath, with: .color(theme.border.opacity(0.85)), lineWidth: 1)
        context.draw(resolved, at: anchor, anchor: .center)
    }

    @ViewBuilder
    private func annotationView(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .medium, design: .monospaced))
            .foregroundStyle(theme.frost.opacity(0.9))
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(theme.panel.opacity(0.86))
                    .stroke(theme.border, lineWidth: 1)
            )
    }
}
