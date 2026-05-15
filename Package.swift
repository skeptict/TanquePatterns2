// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TanquePatterns2",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "GeometryKernel", targets: ["GeometryKernel"]),
        .library(name: "ConstructionKit", targets: ["ConstructionKit"]),
        .library(name: "RenderingKit", targets: ["RenderingKit"]),
        .library(name: "TanquePatternsStudio", targets: ["TanquePatternsStudio"]),
        .executable(name: "TanquePatterns2", targets: ["TanquePatterns2"])
    ],
    targets: [
        .target(name: "GeometryKernel"),
        .target(
            name: "ConstructionKit",
            dependencies: ["GeometryKernel"]
        ),
        .target(
            name: "RenderingKit",
            dependencies: ["GeometryKernel", "ConstructionKit"]
        ),
        .target(
            name: "TanquePatternsStudio",
            dependencies: ["ConstructionKit", "RenderingKit"],
            path: "Sources/TanquePatternsStudio"
        ),
        .executableTarget(
            name: "TanquePatterns2",
            dependencies: ["TanquePatternsStudio"],
            path: "Sources/TanquePatterns2"
        ),
        .testTarget(
            name: "GeometryKernelTests",
            dependencies: ["GeometryKernel"]
        ),
        .testTarget(
            name: "ConstructionKitTests",
            dependencies: ["ConstructionKit", "GeometryKernel"]
        ),
        .testTarget(
            name: "RenderingKitTests",
            dependencies: ["RenderingKit", "ConstructionKit"]
        ),
        .testTarget(
            name: "TanquePatternsStudioTests",
            dependencies: ["TanquePatternsStudio"]
        )
    ]
)
