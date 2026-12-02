import FoodDatabaseBuilder
import Foundation
import GRDB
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

extension BrandedFoodsFixture {
    /// Builds the fixture index into a file and returns where it is, as an asset pack would
    /// leave it. `removingFoodsNamedLike` drops Foods whose name matches the SQL `LIKE`
    /// pattern, standing in for an older release that didn't have them yet.
    static func buildFile(removingFoodsNamedLike pattern: String? = nil) throws -> URL {
        let output = temporaryURL()
        try BrandedFoodsBuilder(release: release).build(to: output)
        if let pattern {
            let writer = try DatabaseQueue(path: output.path)
            try writer.write { db in
                try db.execute(sql: "DELETE FROM barcode WHERE foodId IN (SELECT id FROM food WHERE name LIKE ?)", arguments: [pattern])
                try db.execute(sql: "DELETE FROM food WHERE name LIKE ?", arguments: [pattern])
            }
        }
        return output
    }
}
