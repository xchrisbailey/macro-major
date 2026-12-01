// swift-tools-version: 6.2
// Macro Major's domain, storage and food data. Kept free of iOS-only frameworks
// so `swift test` runs on the macOS host.
import PackageDescription

let package = Package(
    name: "MacroMajorKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "MacroMajorKit", targets: ["MacroMajorKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift", from: "7.12.1"),
    ],
    targets: [
        .target(
            name: "MacroMajorKit",
            dependencies: [.product(name: "GRDB", package: "GRDB.swift")]
        ),
        .testTarget(
            name: "MacroMajorKitTests",
            dependencies: ["MacroMajorKit"]
        ),
    ]
)
