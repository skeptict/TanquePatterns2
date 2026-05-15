import Foundation

public struct PlanarTransform: Hashable, Sendable, Codable {
    public var a: Double
    public var b: Double
    public var c: Double
    public var d: Double
    public var tx: Double
    public var ty: Double

    public static let identity = PlanarTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0)

    public init(a: Double, b: Double, c: Double, d: Double, tx: Double, ty: Double) {
        self.a = a
        self.b = b
        self.c = c
        self.d = d
        self.tx = tx
        self.ty = ty
    }

    public static func translation(x: Double, y: Double) -> PlanarTransform {
        PlanarTransform(a: 1, b: 0, c: 0, d: 1, tx: x, ty: y)
    }

    public static func scale(_ scale: Double, anchor: Point2 = .zero) -> PlanarTransform {
        translation(x: anchor.x, y: anchor.y)
            .concatenating(PlanarTransform(a: scale, b: 0, c: 0, d: scale, tx: 0, ty: 0))
            .concatenating(translation(x: -anchor.x, y: -anchor.y))
    }

    public static func rotation(_ angle: Double, anchor: Point2 = .zero) -> PlanarTransform {
        let cosine = cos(angle)
        let sine = sin(angle)
        let rotation = PlanarTransform(a: cosine, b: sine, c: -sine, d: cosine, tx: 0, ty: 0)

        return translation(x: anchor.x, y: anchor.y)
            .concatenating(rotation)
            .concatenating(translation(x: -anchor.x, y: -anchor.y))
    }

    public func concatenating(_ other: PlanarTransform) -> PlanarTransform {
        PlanarTransform(
            a: (a * other.a) + (c * other.b),
            b: (b * other.a) + (d * other.b),
            c: (a * other.c) + (c * other.d),
            d: (b * other.c) + (d * other.d),
            tx: (a * other.tx) + (c * other.ty) + tx,
            ty: (b * other.tx) + (d * other.ty) + ty
        )
    }

    public func applying(to point: Point2) -> Point2 {
        Point2(
            x: (a * point.x) + (c * point.y) + tx,
            y: (b * point.x) + (d * point.y) + ty
        )
    }

    public func applying(to vector: Vector2) -> Vector2 {
        Vector2(
            dx: (a * vector.dx) + (c * vector.dy),
            dy: (b * vector.dx) + (d * vector.dy)
        )
    }
}

public extension Point2 {
    func applying(_ transform: PlanarTransform) -> Point2 {
        transform.applying(to: self)
    }
}

public extension LineSegment2 {
    func applying(_ transform: PlanarTransform) -> LineSegment2 {
        LineSegment2(start: start.applying(transform), end: end.applying(transform))
    }
}

public extension Polygon2 {
    func applying(_ transform: PlanarTransform) -> Polygon2 {
        Polygon2(vertices: vertices.map { $0.applying(transform) })
    }
}
