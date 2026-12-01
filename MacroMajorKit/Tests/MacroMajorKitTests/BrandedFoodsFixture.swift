import FoodDatabaseBuilder
import Foundation
import MacroMajorKit

/// Builds branded foods indexes from the small USDA Branded Foods CSV fixture, through the
/// real builder, into temporary files opened read-only the way the app opens the real one.
enum BrandedFoodsFixture {
    static var release: URL {
        Bundle.module.url(forResource: "USDAFixtures", withExtension: nil)!.appending(path: "Branded")
    }

    static func temporaryURL() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "branded-foods-\(UUID().uuidString).sqlite")
    }

    static func build() throws -> BrandedFoodsIndex {
        let output = temporaryURL()
        try BrandedFoodsBuilder(release: release).build(to: output)
        return try BrandedFoodsIndex.open(at: output)
    }
}

extension FoodReference {
    /// A Branded food is known by its barcode, in `Barcode`'s canonical form.
    static func branded(_ barcode: String) -> FoodReference {
        FoodReference(source: .branded, identifier: barcode)
    }
}
