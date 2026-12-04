import Foundation
import GRDB

extension Logbook {
    /// Keeps an Open Food Facts product the user chose from "Search more" on the phone, as a
    /// scanned one is, so history, Log again and later scans find it without going online.
    /// Logging does this by itself; call it when a product is chosen without being logged,
    /// such as for a Saved meal. Does nothing for Foods from other sources.
    public func keepOpenFoodFactsProduct(_ food: Food) throws {
        let now = now()
        try database.writer.write { db in try Self.keepOpenFoodFactsProduct(food, at: now, in: db) }
    }

    static func keepOpenFoodFactsProduct(_ food: Food, at now: Date, in db: Database) throws {
        guard let product = OpenFoodFactsProduct(food) else { return }
        // Logging a kept product again shouldn't rewrite it.
        guard try cachedProduct(product.barcode, in: db) != product else { return }
        try cache(product, at: now, in: db)
    }
}

extension OpenFoodFactsProduct {
    /// The product an Open Food Facts Food stands for; `nil` for other sources.
    init?(_ food: Food) {
        guard food.source == .openFoodFacts, let barcode = Barcode(food.reference.identifier) else { return nil }
        self.init(
            barcode: barcode,
            name: food.name,
            nutritionPer100Grams: food.nutritionPer100Grams,
            serving: food.measures.first { $0.name == Self.servingName },
            package: food.measures.first { $0.name == Self.packageName }
        )
    }
}
