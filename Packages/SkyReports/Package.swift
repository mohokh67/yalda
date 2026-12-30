// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SkyReports",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "SkyReports", targets: ["SkyReports"]),
    ],
    dependencies: [
        .package(path: "../AstronomyEngine"),
    ],
    targets: [
        .target(name: "SkyReports", dependencies: ["AstronomyEngine"]),
        .testTarget(name: "SkyReportsTests", dependencies: ["SkyReports"]),
    ]
)
