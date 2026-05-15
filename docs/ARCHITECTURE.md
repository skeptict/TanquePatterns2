# Architecture

## Principles

The MVP is organized around one rule: construction logic owns the pattern. The UI never draws hardcoded ornament directly; it asks the construction engine for visible entities at a given step and then renders them.

## Modules

### `GeometryKernel`

The kernel contains precise, reusable mathematical types and operations:

- `Point2`, `Vector2`, `Bounds2`
- `Line2`, `LineSegment2`, `Ray2`
- `Circle2`, `Polygon2`, `RadialDivision2`
- intersections for line-line, segment-segment, line-circle, and circle-circle
- affine transforms through `PlanarTransform`
- subdivision helpers
- snapping and constraint evaluation

This module is intentionally UI-free and suitable for reuse in future editing tools, tiling systems, or export pipelines.

### `ConstructionKit`

The construction layer turns geometry into inspectable draft sequences:

- `ConstructionOperation`: one ordered geometric action
- `ConstructionState`: named geometric references plus renderable entities
- `ConstructionStepRecord`: replay metadata for one stage
- `ConstructionResult`: frozen result for rendering and playback
- `PatternLibrary`: procedural constructions built from operations

The current MVP includes two constructions:

- an eightfold star rosette derived from a governing circle, radial divisions, two inscribed squares, and their intersections
- a sixfold hexagram derived from a governing circle, a regular hexagon, two alternating equilateral triangles, and a derived inner hexagon

### `RenderingKit`

The renderer maps abstract construction entities onto a styled SwiftUI canvas:

- `TanqueTheme`: matte-black and warm-gold visual language
- `ViewportTransform`: fit, zoom, and pan conversion from world coordinates to view space
- `PatternCanvas`: layered rendering for guides, emphasis, final lines, and overlays
- `SVGExporter`: vector serialization of a construction result using the same scene ordering and style tokens

This keeps visual output modular and interchangeable without contaminating the kernel with UI concerns.

### `TanquePatterns2`

The app target applies MVVM around the reusable core:

- `PatternStudioViewModel`: playback, visibility toggles, viewport state, export flow
- `TransportBar`, `InspectorSidebar`, `PatternViewportView`: SwiftUI presentation
- `PatternExportService`: macOS PNG export through `ImageRenderer`

## Playback Model

Each operation introduces renderable entities at a specific step. Playback is a simple reveal system:

1. entities gain a `minimumVisibleStep`
2. optional `maximumVisibleStep` hides scaffolding later
3. the active step exposes a focus set for highlight styling

This is enough for book-like instructional playback while leaving room for future timeline interpolation and animated drafting.

## Extension Points

- add more patterns by composing new `ConstructionOperation` sequences
- expand `GeometricConstraint` into a real constraint solver
- add SVG export by traversing `ConstructionResult.entities`
- add annotation layers with richer text and callout geometry
- store authored operations for future recording/edit history
- extract gesture and viewport state for iPad-specific interaction models
