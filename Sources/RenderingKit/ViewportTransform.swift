import CoreGraphics
import GeometryKernel

public struct ViewportTransform {
    public var bounds: Bounds2
    public var size: CGSize
    public var zoom: Double
    public var pan: CGSize
    public var padding: CGFloat

    public init(
        bounds: Bounds2,
        size: CGSize,
        zoom: Double,
        pan: CGSize,
        padding: CGFloat = 72
    ) {
        self.bounds = bounds
        self.size = size
        self.zoom = zoom
        self.pan = pan
        self.padding = padding
    }

    public var scale: CGFloat {
        let drawableWidth = max(size.width - (padding * 2), 1)
        let drawableHeight = max(size.height - (padding * 2), 1)
        let worldWidth = max(CGFloat(bounds.width), 0.001)
        let worldHeight = max(CGFloat(bounds.height), 0.001)
        let fit = min(drawableWidth / worldWidth, drawableHeight / worldHeight)
        return fit * CGFloat(zoom)
    }

    public func point(_ point: Point2) -> CGPoint {
        let centeredX = CGFloat(point.x - bounds.center.x) * scale
        let centeredY = CGFloat(point.y - bounds.center.y) * scale

        return CGPoint(
            x: (size.width / 2) + centeredX + pan.width,
            y: (size.height / 2) - centeredY + pan.height
        )
    }

    public func length(_ value: Double) -> CGFloat {
        CGFloat(value) * scale
    }
}
