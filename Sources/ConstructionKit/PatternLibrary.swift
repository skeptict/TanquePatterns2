import Foundation
import GeometryKernel

public enum PatternLibrary {
    public static func eightPointStar(radius: Double = 1.0) -> ConstructionSequence {
        let definition = PatternDefinition.eightPointStar

        return ConstructionSequence(
            title: definition.title,
            summary: definition.summary,
            operations: [
                establishCircle(radius: radius),
                markCardinalAxes(),
                divideIntoEight(),
                inscribePrimarySquare(),
                inscribeRotatedSquare(),
                deriveStarOutline(),
                revealFinalRosette()
            ]
        )
    }

    public static func sixPointHexagram(radius: Double = 1.0) -> ConstructionSequence {
        let definition = PatternDefinition.sixPointHexagram

        return ConstructionSequence(
            title: definition.title,
            summary: definition.summary,
            operations: [
                establishCircle(radius: radius),
                divideIntoSix(),
                inscribeHexagon(),
                traceAscendingTriangle(),
                traceDescendingTriangle(),
                deriveInnerHexagon(),
                revealFinalHexagram()
            ]
        )
    }

    public static func tenfoldRosette(radius: Double = 1.0) -> ConstructionSequence {
        let definition = PatternDefinition.tenfoldRosette

        return ConstructionSequence(
            title: definition.title,
            summary: definition.summary,
            operations: [
                establishCircle(radius: radius),
                divideIntoTen(),
                inscribeDecagon(),
                traceDecagram(),
                deriveTenfoldInnerRings(),
                revealFinalTenfoldRosette()
            ]
        )
    }

    private static func establishCircle(radius: Double) -> ConstructionOperation {
        ConstructionOperation(
            title: "Establish Governing Circle",
            detail: "Start with a centered construction circle that defines the working field and the proportional radius for every later step."
        ) { state in
            let center = Point2.zero
            let circle = Circle2(center: center, radius: radius)

            state.store(point: center, named: "center")
            state.store(circle: circle, named: "governing-circle")

            let ids = [
                state.addEntity(id: "guide.circle", role: .guide, style: ConstructionStyles.guide, element: .circle(circle)),
                state.addEntity(id: "guide.center", role: .guide, style: ConstructionStyles.controlPoint, element: .point(center))
            ]
            state.addAnnotation(
                id: "annotation.governing-circle",
                text: "The governing circle fixes the field and radius for every later construction.",
                anchor: Point2(x: -radius * 0.35, y: radius * 0.72),
                leaderTarget: center
            )

            return OperationOutcome(
                revealedEntityIDs: ids,
                focusEntityIDs: ["guide.circle"],
                instructionalOverlay: "A single circle governs the pattern. All later divisions are derived from this radius."
            )
        }
    }

    private static func markCardinalAxes() -> ConstructionOperation {
        ConstructionOperation(
            title: "Mark Cardinal Axes",
            detail: "Draw horizontal and vertical diameters to locate the four primary points on the circumference."
        ) { state in
            let circle = try state.circle(named: "governing-circle")

            let east = circle.point(at: 0)
            let north = circle.point(at: .pi / 2)
            let west = circle.point(at: .pi)
            let south = circle.point(at: .pi * 1.5)

            state.store(point: east, named: "east")
            state.store(point: north, named: "north")
            state.store(point: west, named: "west")
            state.store(point: south, named: "south")

            let horizontal = try Line2.through(west, east).unwrap("horizontal-axis")
            let vertical = try Line2.through(south, north).unwrap("vertical-axis")
            state.store(line: horizontal, named: "horizontal-axis")
            state.store(line: vertical, named: "vertical-axis")

            let pointIDs = ["east", "north", "west", "south"].map { name in
                state.addEntity(id: "point.\(name)", role: .guide, style: ConstructionStyles.controlPoint, element: .point(try! state.point(named: name)))
            }

            let axisIDs = [
                state.addEntity(
                    id: "axis.horizontal",
                    role: .guide,
                    style: ConstructionStyles.axis,
                    element: .lineSegment(LineSegment2(start: west, end: east))
                ),
                state.addEntity(
                    id: "axis.vertical",
                    role: .guide,
                    style: ConstructionStyles.axis,
                    element: .lineSegment(LineSegment2(start: south, end: north))
                )
            ]
            state.addAnnotation(
                id: "annotation.cardinal-axes",
                text: "Cardinal diameters locate the first four stations on the circumference.",
                anchor: Point2(x: circle.radius * 0.45, y: circle.radius * 0.72),
                leaderTarget: north
            )

            return OperationOutcome(
                revealedEntityIDs: pointIDs + axisIDs,
                focusEntityIDs: axisIDs,
                instructionalOverlay: "The cardinal axes create the four anchor points of the first square."
            )
        }
    }

    private static func divideIntoEight() -> ConstructionOperation {
        ConstructionOperation(
            title: "Divide the Circle into Eight",
            detail: "Introduce the diagonal diameters to create eight equal angular divisions around the circle."
        ) { state in
            let circle = try state.circle(named: "governing-circle")
            let division = RadialDivision2(center: circle.center, radius: circle.radius, count: 8)
            let points = division.points

            let northeast = points[1]
            let northwest = points[3]
            let southwest = points[5]
            let southeast = points[7]

            state.store(point: northeast, named: "northeast")
            state.store(point: northwest, named: "northwest")
            state.store(point: southwest, named: "southwest")
            state.store(point: southeast, named: "southeast")
            state.store(polygon: Polygon2(vertices: points), named: "division-octagon")

            let diagonalA = try Line2.through(southwest, northeast).unwrap("diagonal-a")
            let diagonalB = try Line2.through(northwest, southeast).unwrap("diagonal-b")
            state.store(line: diagonalA, named: "diagonal-a")
            state.store(line: diagonalB, named: "diagonal-b")

            let pointIDs = ["northeast", "northwest", "southwest", "southeast"].map { name in
                state.addEntity(id: "point.\(name)", role: .guide, style: ConstructionStyles.controlPoint, element: .point(try! state.point(named: name)))
            }

            let diagonalIDs = [
                state.addEntity(
                    id: "axis.diagonal-a",
                    role: .guide,
                    style: ConstructionStyles.axis,
                    element: .lineSegment(LineSegment2(start: southwest, end: northeast))
                ),
                state.addEntity(
                    id: "axis.diagonal-b",
                    role: .guide,
                    style: ConstructionStyles.axis,
                    element: .lineSegment(LineSegment2(start: northwest, end: southeast))
                )
            ]
            state.addAnnotation(
                id: "annotation.eight-division",
                text: "Diagonal diameters complete the eight equal angular divisions.",
                anchor: Point2(x: circle.radius * 0.58, y: circle.radius * -0.72),
                leaderTarget: southeast
            )

            return OperationOutcome(
                revealedEntityIDs: pointIDs + diagonalIDs,
                focusEntityIDs: diagonalIDs,
                instructionalOverlay: "The diagonal diameters complete the eightfold radial division."
            )
        }
    }

    private static func inscribePrimarySquare() -> ConstructionOperation {
        ConstructionOperation(
            title: "Inscribe Primary Square",
            detail: "Connect the four cardinal points to form the first square, oriented on its point."
        ) { state in
            let square = Polygon2(vertices: [
                try state.point(named: "east"),
                try state.point(named: "north"),
                try state.point(named: "west"),
                try state.point(named: "south")
            ])
            state.store(polygon: square, named: "primary-square")

            let id = state.addEntity(
                id: "guide.primary-square",
                role: .emphasis,
                style: ConstructionStyles.highlight,
                element: .polygon(square)
            )
            state.addAnnotation(
                id: "annotation.primary-square",
                text: "The first square is drawn directly from the four cardinal points.",
                anchor: Point2(x: -0.62, y: -0.12),
                leaderTarget: square.vertices[1]
            )

            return OperationOutcome(
                revealedEntityIDs: [id],
                instructionalOverlay: "The cardinal points define a square rotated forty-five degrees to the frame."
            )
        }
    }

    private static func inscribeRotatedSquare() -> ConstructionOperation {
        ConstructionOperation(
            title: "Inscribe Rotated Square",
            detail: "Connect the diagonal points to form a second square. Their overlap generates the eight-pointed star logic."
        ) { state in
            let square = Polygon2(vertices: [
                try state.point(named: "northeast"),
                try state.point(named: "northwest"),
                try state.point(named: "southwest"),
                try state.point(named: "southeast")
            ])
            state.store(polygon: square, named: "rotated-square")

            let id = state.addEntity(
                id: "guide.rotated-square",
                role: .emphasis,
                style: ConstructionStyles.highlight,
                element: .polygon(square)
            )
            state.addAnnotation(
                id: "annotation.rotated-square",
                text: "The second square interlocks with the first and prepares the star intersections.",
                anchor: Point2(x: 0.58, y: 0.14),
                leaderTarget: square.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: [id],
                instructionalOverlay: "A second inscribed square creates the interlocking geometry needed for the star."
            )
        }
    }

    private static func deriveStarOutline() -> ConstructionOperation {
        ConstructionOperation(
            title: "Derive Star Intersections",
            detail: "Intersect the two squares and trace the stepped eight-pointed star outline through alternating outer and inner points."
        ) { state in
            let primary = try state.polygon(named: "primary-square")
            let rotated = try state.polygon(named: "rotated-square")
            let center = try state.point(named: "center")
            let outerOctagon = try state.polygon(named: "division-octagon")

            let innerPoints = intersections(between: primary.edges, and: rotated.edges)
            guard innerPoints.count == 8 else {
                throw ConstructionError.intersectionFailure("Expected eight square intersections but found \(innerPoints.count).")
            }

            let sortedOuter = sortAroundCenter(outerOctagon.vertices, center: center)
            let sortedInner = sortAroundCenter(innerPoints, center: center)
            let outline = zip(sortedOuter, sortedInner).flatMap { [$0, $1] }

            let starOutline = Polygon2(vertices: outline)
            let innerOctagon = Polygon2(vertices: sortedInner)

            state.store(polygon: innerOctagon, named: "inner-octagon")
            state.store(polygon: starOutline, named: "star-outline")

            let ids = [
                state.addEntity(
                    id: "guide.inner-octagon",
                    role: .guide,
                    style: ConstructionStyles.guide,
                    element: .polygon(innerOctagon)
                ),
                state.addEntity(
                    id: "guide.star-outline",
                    role: .emphasis,
                    style: ConstructionStyles.accent,
                    element: .polygon(starOutline)
                )
            ]
            state.addAnnotation(
                id: "annotation.star-outline",
                text: "Alternate outer divisions and inner crossings to trace the eight-point outline.",
                anchor: Point2(x: -0.12, y: -0.78),
                leaderTarget: sortedInner[0]
            )

            return OperationOutcome(
                revealedEntityIDs: ids,
                focusEntityIDs: ["guide.star-outline"],
                instructionalOverlay: "The star is not guessed; it is traced from the exact intersection points created by the paired squares."
            )
        }
    }

    private static func revealFinalRosette() -> ConstructionOperation {
        ConstructionOperation(
            title: "Reveal Final Rosette",
            detail: "Reduce the scaffolding and emphasize the governing rosette: the outer octagon, the inner octagon, and the derived star outline."
        ) { state in
            let outerOctagon = try state.polygon(named: "division-octagon")
            let innerOctagon = try state.polygon(named: "inner-octagon")
            let starOutline = try state.polygon(named: "star-outline")

            let visibleGuideIDs = state.entities
                .filter { $0.role == .guide || $0.id.hasPrefix("guide.") || $0.id.hasPrefix("axis.") || $0.id.hasPrefix("point.") }
                .map(\.id)

            state.setMaximumVisibleStep(6, forEntityIDs: visibleGuideIDs)

            let ids = [
                state.addEntity(
                    id: "final.outer-octagon",
                    role: .finalPattern,
                    style: ConstructionStyles.finalPattern,
                    element: .polygon(outerOctagon)
                ),
                state.addEntity(
                    id: "final.inner-octagon",
                    role: .finalPattern,
                    style: RenderStyle(lineWidth: 1.25, opacity: 0.9, color: .gold),
                    element: .polygon(innerOctagon)
                ),
                state.addEntity(
                    id: "final.star-outline",
                    role: .finalPattern,
                    style: RenderStyle(lineWidth: 2.1, opacity: 1, color: .gold),
                    element: .polygon(starOutline)
                )
            ]
            state.addAnnotation(
                id: "annotation.final-rosette",
                text: "The scaffold falls away and the resolved rosette remains.",
                anchor: Point2(x: 0, y: 0.84),
                leaderTarget: starOutline.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: ids,
                focusEntityIDs: ids,
                hiddenEntityIDs: visibleGuideIDs,
                instructionalOverlay: "The instructional scaffolding drops away, leaving the resolved eightfold rosette."
            )
        }
    }

    private static func divideIntoSix() -> ConstructionOperation {
        ConstructionOperation(
            title: "Divide the Circle into Six",
            detail: "Mark six equally spaced points around the circumference and connect opposite pairs to establish the sixfold axis system."
        ) { state in
            let circle = try state.circle(named: "governing-circle")
            let division = RadialDivision2(center: circle.center, radius: circle.radius, count: 6)
            let points = division.points
            let names = ["east", "northeast", "northwest", "west", "southwest", "southeast"]

            for (name, point) in zip(names, points) {
                state.store(point: point, named: name)
            }

            state.store(polygon: Polygon2(vertices: points), named: "outer-hexagon")

            let diameterPairs: [(String, Point2, Point2)] = [
                ("axis-east-west", points[0], points[3]),
                ("axis-northeast-southwest", points[1], points[4]),
                ("axis-northwest-southeast", points[2], points[5])
            ]

            var revealedIDs: [String] = names.map { name in
                state.addEntity(
                    id: "point.\(name)",
                    role: .guide,
                    style: ConstructionStyles.controlPoint,
                    element: .point(try! state.point(named: name))
                )
            }

            for (name, start, end) in diameterPairs {
                let line = try Line2.through(start, end).unwrap(name)
                state.store(line: line, named: name)
                revealedIDs.append(
                    state.addEntity(
                        id: name,
                        role: .guide,
                        style: ConstructionStyles.axis,
                        element: .lineSegment(LineSegment2(start: start, end: end))
                    )
                )
            }
            state.addAnnotation(
                id: "annotation.six-division",
                text: "Six equal stations around the circle establish the hexagonal construction field.",
                anchor: Point2(x: circle.radius * -0.28, y: circle.radius * 0.76),
                leaderTarget: points[1]
            )

            return OperationOutcome(
                revealedEntityIDs: revealedIDs,
                focusEntityIDs: diameterPairs.map { $0.0 },
                instructionalOverlay: "The circle is divided into six equal stations, producing the axial framework of the hexagon."
            )
        }
    }

    private static func inscribeHexagon() -> ConstructionOperation {
        ConstructionOperation(
            title: "Inscribe the Hexagon",
            detail: "Connect the six circumferential points in sequence. The governing circle and the hexagon now share a common rhythm."
        ) { state in
            let hexagon = try state.polygon(named: "outer-hexagon")

            let id = state.addEntity(
                id: "guide.outer-hexagon",
                role: .emphasis,
                style: ConstructionStyles.highlight,
                element: .polygon(hexagon)
            )
            state.addAnnotation(
                id: "annotation.hexagon",
                text: "The regular hexagon is inscribed by connecting the six circumferential stations.",
                anchor: Point2(x: -0.56, y: -0.18),
                leaderTarget: hexagon.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: [id],
                focusEntityIDs: [id],
                instructionalOverlay: "A regular hexagon emerges directly from the six equal divisions of the circle."
            )
        }
    }

    private static func traceAscendingTriangle() -> ConstructionOperation {
        ConstructionOperation(
            title: "Trace First Triangle",
            detail: "Join alternating vertices of the hexagon to draw the first equilateral triangle."
        ) { state in
            let triangle = Polygon2(vertices: [
                try state.point(named: "east"),
                try state.point(named: "northwest"),
                try state.point(named: "southwest")
            ])
            state.store(polygon: triangle, named: "ascending-triangle")

            let id = state.addEntity(
                id: "guide.ascending-triangle",
                role: .emphasis,
                style: ConstructionStyles.highlight,
                element: .polygon(triangle)
            )
            state.addAnnotation(
                id: "annotation.ascending-triangle",
                text: "Alternating vertices define the first equilateral triangle.",
                anchor: Point2(x: 0.52, y: 0.52),
                leaderTarget: triangle.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: [id],
                focusEntityIDs: [id],
                instructionalOverlay: "Alternating vertices create an equilateral triangle anchored precisely to the hexagon."
            )
        }
    }

    private static func traceDescendingTriangle() -> ConstructionOperation {
        ConstructionOperation(
            title: "Trace Second Triangle",
            detail: "Join the remaining alternating vertices to form the counter-triangle and complete the star logic."
        ) { state in
            let triangle = Polygon2(vertices: [
                try state.point(named: "northeast"),
                try state.point(named: "west"),
                try state.point(named: "southeast")
            ])
            state.store(polygon: triangle, named: "descending-triangle")

            let id = state.addEntity(
                id: "guide.descending-triangle",
                role: .emphasis,
                style: ConstructionStyles.accent,
                element: .polygon(triangle)
            )
            state.addAnnotation(
                id: "annotation.descending-triangle",
                text: "The counter-triangle completes the interlocking hexagram.",
                anchor: Point2(x: 0.54, y: -0.56),
                leaderTarget: triangle.vertices[1]
            )

            return OperationOutcome(
                revealedEntityIDs: [id],
                focusEntityIDs: [id],
                instructionalOverlay: "The second alternating triangle interlocks with the first to produce the six-point star."
            )
        }
    }

    private static func deriveInnerHexagon() -> ConstructionOperation {
        ConstructionOperation(
            title: "Derive the Inner Hexagon",
            detail: "Use the intersections of the two triangles to locate the smaller central hexagon."
        ) { state in
            let ascending = try state.polygon(named: "ascending-triangle")
            let descending = try state.polygon(named: "descending-triangle")
            let center = try state.point(named: "center")

            let innerPoints = intersections(between: ascending.edges, and: descending.edges)
            guard innerPoints.count == 6 else {
                throw ConstructionError.intersectionFailure("Expected six triangle intersections but found \(innerPoints.count).")
            }

            let innerHexagon = Polygon2(vertices: sortAroundCenter(innerPoints, center: center))
            state.store(polygon: innerHexagon, named: "inner-hexagon")

            let id = state.addEntity(
                id: "guide.inner-hexagon",
                role: .guide,
                style: ConstructionStyles.guide,
                element: .polygon(innerHexagon)
            )
            state.addAnnotation(
                id: "annotation.inner-hexagon",
                text: "The central hexagon is generated by the triangle crossings rather than guessed.",
                anchor: Point2(x: -0.16, y: -0.72),
                leaderTarget: innerHexagon.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: [id],
                focusEntityIDs: [id],
                instructionalOverlay: "The central hexagon is not imposed; it is generated by the exact crossings of the paired triangles."
            )
        }
    }

    private static func revealFinalHexagram() -> ConstructionOperation {
        ConstructionOperation(
            title: "Reveal Final Hexagram",
            detail: "Reduce the scaffolding and emphasize the resolved sixfold ornament: the outer hexagon, the inner hexagon, and the paired triangles."
        ) { state in
            let outerHexagon = try state.polygon(named: "outer-hexagon")
            let innerHexagon = try state.polygon(named: "inner-hexagon")
            let ascending = try state.polygon(named: "ascending-triangle")
            let descending = try state.polygon(named: "descending-triangle")

            let guideIDs = state.entities
                .filter { $0.role == .guide || $0.id.hasPrefix("guide.") || $0.id.hasPrefix("point.") || $0.id.hasPrefix("axis-") }
                .map(\.id)

            state.setMaximumVisibleStep(6, forEntityIDs: guideIDs)

            let ids = [
                state.addEntity(
                    id: "final.outer-hexagon",
                    role: .finalPattern,
                    style: ConstructionStyles.finalPattern,
                    element: .polygon(outerHexagon)
                ),
                state.addEntity(
                    id: "final.inner-hexagon",
                    role: .finalPattern,
                    style: RenderStyle(lineWidth: 1.25, opacity: 0.92, color: .gold),
                    element: .polygon(innerHexagon)
                ),
                state.addEntity(
                    id: "final.ascending-triangle",
                    role: .finalPattern,
                    style: RenderStyle(lineWidth: 1.8, opacity: 1, color: .gold),
                    element: .polygon(ascending)
                ),
                state.addEntity(
                    id: "final.descending-triangle",
                    role: .finalPattern,
                    style: RenderStyle(lineWidth: 1.8, opacity: 0.98, color: .ember),
                    element: .polygon(descending)
                )
            ]
            state.addAnnotation(
                id: "annotation.final-hexagram",
                text: "The final sixfold ornament is read as triangles framed by concentric hexagons.",
                anchor: Point2(x: 0, y: 0.82),
                leaderTarget: innerHexagon.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: ids,
                focusEntityIDs: ids,
                hiddenEntityIDs: guideIDs,
                instructionalOverlay: "The visible ornament resolves into a hexagram framed by concentric hexagons."
            )
        }
    }

    private static func divideIntoTen() -> ConstructionOperation {
        ConstructionOperation(
            title: "Divide the Circle into Ten",
            detail: "Mark ten equal circumferential stations and connect opposite points to set the tenfold frame."
        ) { state in
            let circle = try state.circle(named: "governing-circle")
            let division = RadialDivision2(center: circle.center, radius: circle.radius, count: 10)
            let points = division.points
            let names = (0..<10).map { "decagon-\($0)" }

            for (name, point) in zip(names, points) {
                state.store(point: point, named: name)
            }

            state.store(polygon: Polygon2(vertices: points), named: "outer-decagon")

            let diameterPairs = (0..<5).map { index in
                ("axis-decagon-\(index)", points[index], points[index + 5])
            }

            var revealedIDs: [String] = names.map { name in
                state.addEntity(
                    id: "point.\(name)",
                    role: .guide,
                    style: ConstructionStyles.controlPoint,
                    element: .point(try! state.point(named: name))
                )
            }

            for (name, start, end) in diameterPairs {
                let line = try Line2.through(start, end).unwrap(name)
                state.store(line: line, named: name)
                revealedIDs.append(
                    state.addEntity(
                        id: name,
                        role: .guide,
                        style: ConstructionStyles.axis,
                        element: .lineSegment(LineSegment2(start: start, end: end))
                    )
                )
            }

            state.addAnnotation(
                id: "annotation.ten-division",
                text: "Ten equal stations around the circle prepare the decagon and the star polygon.",
                anchor: Point2(x: circle.radius * -0.18, y: circle.radius * 0.82),
                leaderTarget: points[1]
            )

            return OperationOutcome(
                revealedEntityIDs: revealedIDs,
                focusEntityIDs: diameterPairs.map { $0.0 },
                instructionalOverlay: "The circle is divided into ten equal stations, creating the decagonal frame."
            )
        }
    }

    private static func inscribeDecagon() -> ConstructionOperation {
        ConstructionOperation(
            title: "Inscribe the Decagon",
            detail: "Connect the ten circumferential stations to reveal the regular decagon."
        ) { state in
            let decagon = try state.polygon(named: "outer-decagon")

            let id = state.addEntity(
                id: "guide.outer-decagon",
                role: .emphasis,
                style: ConstructionStyles.highlight,
                element: .polygon(decagon)
            )

            state.addAnnotation(
                id: "annotation.outer-decagon",
                text: "The regular decagon emerges directly from the ten equal divisions.",
                anchor: Point2(x: -0.64, y: -0.2),
                leaderTarget: decagon.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: [id],
                focusEntityIDs: [id],
                instructionalOverlay: "Connecting the stations in order produces the decagon."
            )
        }
    }

    private static func traceDecagram() -> ConstructionOperation {
        ConstructionOperation(
            title: "Trace the Decagram",
            detail: "Connect every third vertex of the decagon to generate the ten-point star polygon."
        ) { state in
            let outerDecagon = try state.polygon(named: "outer-decagon")
            let order = [0, 3, 6, 9, 2, 5, 8, 1, 4, 7]
            let decagram = Polygon2(vertices: order.map { outerDecagon.vertices[$0] })

            state.store(polygon: decagram, named: "decagram")

            let id = state.addEntity(
                id: "guide.decagram",
                role: .emphasis,
                style: ConstructionStyles.accent,
                element: .polygon(decagram)
            )

            state.addAnnotation(
                id: "annotation.decagram",
                text: "A step-of-three connection around the decagon creates the decagram scaffold.",
                anchor: Point2(x: 0.54, y: 0.5),
                leaderTarget: decagram.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: [id],
                focusEntityIDs: [id],
                instructionalOverlay: "The decagram is traced by skipping two vertices at each connection."
            )
        }
    }

    private static func deriveTenfoldInnerRings() -> ConstructionOperation {
        ConstructionOperation(
            title: "Derive Inner Rings",
            detail: "Use the decagram intersections to separate a smaller inner decagon and a larger middle decagon."
        ) { state in
            let center = try state.point(named: "center")
            let decagram = try state.polygon(named: "decagram")
            let intersections = selfIntersections(of: decagram.edges)
            guard intersections.count == 20 else {
                throw ConstructionError.intersectionFailure("Expected twenty decagram intersections but found \(intersections.count).")
            }

            let radiusThreshold = intersections
                .map { center.distance(to: $0) }
                .reduce(0, +) / Double(intersections.count)

            let innerRingPoints = intersections.filter { center.distance(to: $0) < radiusThreshold }
            let middleRingPoints = intersections.filter { center.distance(to: $0) >= radiusThreshold }

            guard innerRingPoints.count == 10, middleRingPoints.count == 10 else {
                throw ConstructionError.intersectionFailure("Expected two ten-point rings from the decagram intersections.")
            }

            let innerDecagon = Polygon2(vertices: sortAroundCenter(innerRingPoints, center: center))
            let middleDecagon = Polygon2(vertices: sortAroundCenter(middleRingPoints, center: center))

            state.store(polygon: innerDecagon, named: "inner-decagon")
            state.store(polygon: middleDecagon, named: "middle-decagon")

            let ids = [
                state.addEntity(
                    id: "guide.middle-decagon",
                    role: .guide,
                    style: ConstructionStyles.guide,
                    element: .polygon(middleDecagon)
                ),
                state.addEntity(
                    id: "guide.inner-decagon",
                    role: .guide,
                    style: ConstructionStyles.guide,
                    element: .polygon(innerDecagon)
                )
            ]

            state.addAnnotation(
                id: "annotation.tenfold-rings",
                text: "The decagram produces two inner rings: a smaller core decagon and a larger surrounding ring.",
                anchor: Point2(x: -0.08, y: -0.84),
                leaderTarget: innerDecagon.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: ids,
                focusEntityIDs: ids,
                instructionalOverlay: "The star crossings yield two distinct inner decagons."
            )
        }
    }

    private static func revealFinalTenfoldRosette() -> ConstructionOperation {
        ConstructionOperation(
            title: "Reveal Final Tenfold Rosette",
            detail: "Reduce the scaffold and emphasize the outer decagon, the decagram, and the two intersection-derived inner rings."
        ) { state in
            let outerDecagon = try state.polygon(named: "outer-decagon")
            let middleDecagon = try state.polygon(named: "middle-decagon")
            let innerDecagon = try state.polygon(named: "inner-decagon")
            let decagram = try state.polygon(named: "decagram")

            let guideIDs = state.entities
                .filter { $0.role == .guide || $0.id.hasPrefix("guide.") || $0.id.hasPrefix("point.") || $0.id.hasPrefix("axis-decagon-") }
                .map(\.id)

            state.setMaximumVisibleStep(5, forEntityIDs: guideIDs)

            let ids = [
                state.addEntity(
                    id: "final.outer-decagon",
                    role: .finalPattern,
                    style: ConstructionStyles.finalPattern,
                    element: .polygon(outerDecagon)
                ),
                state.addEntity(
                    id: "final.middle-decagon",
                    role: .finalPattern,
                    style: RenderStyle(lineWidth: 1.3, opacity: 0.92, color: .gold),
                    element: .polygon(middleDecagon)
                ),
                state.addEntity(
                    id: "final.inner-decagon",
                    role: .finalPattern,
                    style: RenderStyle(lineWidth: 1.2, opacity: 0.88, color: .ember),
                    element: .polygon(innerDecagon)
                ),
                state.addEntity(
                    id: "final.decagram",
                    role: .finalPattern,
                    style: RenderStyle(lineWidth: 2.0, opacity: 1, color: .gold),
                    element: .polygon(decagram)
                )
            ]

            state.addAnnotation(
                id: "annotation.final-tenfold",
                text: "The final tenfold rosette is read as a decagram stabilized by two intersection-derived rings.",
                anchor: Point2(x: 0, y: 0.86),
                leaderTarget: innerDecagon.vertices[0]
            )

            return OperationOutcome(
                revealedEntityIDs: ids,
                focusEntityIDs: ids,
                hiddenEntityIDs: guideIDs,
                instructionalOverlay: "The resolved tenfold ornament holds the decagram inside nested decagonal rings."
            )
        }
    }

    private static func intersections(between first: [LineSegment2], and second: [LineSegment2]) -> [Point2] {
        var points: [Point2] = []

        for firstEdge in first {
            for secondEdge in second {
                points.append(contentsOf: GeometryIntersections.intersect(firstEdge, secondEdge))
            }
        }

        return deduplicating(points)
    }

    private static func selfIntersections(of segments: [LineSegment2]) -> [Point2] {
        var points: [Point2] = []

        for firstIndex in segments.indices {
            for secondIndex in segments.indices where secondIndex > firstIndex {
                let distance = secondIndex - firstIndex
                let isAdjacent = distance == 1 || distance == segments.count - 1
                guard !isAdjacent else {
                    continue
                }

                points.append(contentsOf: GeometryIntersections.intersect(segments[firstIndex], segments[secondIndex]))
            }
        }

        return deduplicating(points)
    }

    private static func deduplicating(_ points: [Point2], tolerance: Double = 1.0e-6) -> [Point2] {
        var unique: [Point2] = []

        for point in points {
            if unique.contains(where: { $0.isAlmostEqual(to: point, tolerance: tolerance) }) {
                continue
            }

            unique.append(point)
        }

        return unique
    }

    private static func sortAroundCenter(_ points: [Point2], center: Point2) -> [Point2] {
        points.sorted { lhs, rhs in
            let lhsAngle = atan2(lhs.y - center.y, lhs.x - center.x)
            let rhsAngle = atan2(rhs.y - center.y, rhs.x - center.x)
            return lhsAngle < rhsAngle
        }
    }
}

private extension Optional {
    func unwrap(_ label: String) throws -> Wrapped {
        guard let value = self else {
            throw ConstructionError.invalidState("Unable to derive \(label).")
        }

        return value
    }
}
