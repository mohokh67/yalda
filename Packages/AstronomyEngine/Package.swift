// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "AstronomyEngine",
    products: [
        .library(name: "AstronomyEngine", targets: ["AstronomyEngine"]),
    ],
    targets: [
        .target(
            name: "AstronomyEngine",
            exclude: ["LICENSE", "ORIGIN.md"],
            linkerSettings: [.linkedLibrary("m", .when(platforms: [.linux]))]
        ),
        .testTarget(
            name: "AstronomyEngineTests",
            dependencies: ["AstronomyEngine"],
            resources: [.copy("Reference")]
        ),
    ]
)
