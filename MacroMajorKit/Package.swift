// swift-tools-version: 6.2
// Macro Major's domain, storage and food data. Kept free of iOS-only frameworks
// so `swift test` runs on the macOS host.
import PackageDescription

let package = Package(
    name: "MacroMajorKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "MacroMajorKit", targets: ["MacroMajorKit"]),
        .executable(name: "build-food-databases", targets: ["BuildFoodDatabases"]),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift", from: "7.12.1"),
    ],
    targets: [
        .target(
            name: "MacroMajorKit",
            dependencies: [.product(name: "GRDB", package: "GRDB.swift")]
        ),
        // Turns USDA CSV downloads into the read-only food databases. Never linked into the app.
        .target(
            name: "FoodDatabaseBuilder",
            dependencies: ["MacroMajorKit", .product(name: "GRDB", package: "GRDB.swift")]
        ),
        .executableTarget(
            name: "BuildFoodDatabases",
            dependencies: ["FoodDatabaseBuilder"]
        ),
        .testTarget(
            name: "MacroMajorKitTests",
            dependencies: ["MacroMajorKit", "FoodDatabaseBuilder"],
            resources: [.copy("USDAFixtures")]
        ),
    ]
)
