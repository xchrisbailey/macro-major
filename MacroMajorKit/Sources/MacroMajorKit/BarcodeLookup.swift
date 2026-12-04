import Foundation
import GRDB

/// What a scanned barcode turned out to be.
public enum BarcodeLookupResult: Hashable, Sendable {
    /// A Branded food, Custom food or Open Food Facts product with the barcode, and the
    /// label's serving when it has one.
    case found(Food, serving: Measure?)
    /// Nothing has the barcode. `productName` is Open Food Facts' name for a product it knows
    /// but has no nutrition for, to start a Custom food from.
    case notFound(productName: String?)
}

/// Finds the Food for a scanned barcode: the branded foods index first, then the user's
/// Custom foods and cached Open Food Facts products, then Open Food Facts itself. A product
/// found there is kept on the phone, so scanning it again is instant and works offline.
public struct BarcodeLookup: Sendable {
    let logbook: Logbook
    let brandedFoods: BrandedFoodsIndex?
    let openFoodFacts: OpenFoodFactsClient

    /// `brandedFoods` is `nil` while the index isn't on the phone; lookups then start with
    /// Custom foods.
    public init(logbook: Logbook, brandedFoods: BrandedFoodsIndex? = nil, openFoodFacts: OpenFoodFactsClient) {
        self.logbook = logbook
        self.brandedFoods = brandedFoods
        self.openFoodFacts = openFoodFacts
    }

    /// Throws `OpenFoodFactsError` or `URLError` only when the barcode isn't on the phone and
    /// Open Food Facts couldn't be asked.
    public func food(for barcode: Barcode) async throws -> BarcodeLookupResult {
        if let branded = try await brandedFoods?.food(for: barcode) {
            return .found(branded.food, serving: branded.serving)
        }
        if let stored = try logbook.storedFood(for: barcode) { return stored }
        switch try await openFoodFacts.product(for: barcode) {
        case .found(let product):
            try logbook.cache(product)
            return .found(product.food, serving: product.serving)
        case .notFound(let productName):
            return .notFound(productName: productName)
        }
    }
}

extension Logbook {
    /// The Custom food or cached Open Food Facts product with `barcode`. The user's own
    /// Custom food wins, newest first if several share it.
    func storedFood(for barcode: Barcode) throws -> BarcodeLookupResult? {
        try database.writer.read { db in
            if let custom = try Self.liveCustomFoods
                .filter(Column("barcode") == barcode.digits)
                .order(Column("updatedAt").desc)
                .including(all: StoredFoodRow.measures)
                .asRequest(of: StoredFoodInfo.self)
                .fetchOne(db)?
                .customFood() {
                return .found(custom.food, serving: custom.serving)
            }
            return try Self.cachedProduct(barcode, in: db).map { .found($0.food, serving: $0.serving) }
        }
    }

    /// The cached Open Food Facts product a Food from search or the log refers to.
    func cachedProduct(for reference: FoodReference) throws -> Food? {
        guard reference.source == .openFoodFacts, let barcode = Barcode(reference.identifier) else { return nil }
        return try database.writer.read { db in try Self.cachedProduct(barcode, in: db)?.food }
    }

    static func cachedProduct(_ barcode: Barcode, in db: Database) throws -> OpenFoodFactsProduct? {
        try cachedProducts
            .filter(Column("barcode") == barcode.digits)
            .including(all: StoredFoodRow.measures)
            .asRequest(of: StoredFoodInfo.self)
            .fetchOne(db)?
            .openFoodFactsProduct()
    }

    /// Keeps `product` on the phone, replacing an older copy of it.
    func cache(_ product: OpenFoodFactsProduct) throws {
        let now = now()
        try database.writer.write { db in try Self.cache(product, at: now, in: db) }
    }

    static func cache(_ product: OpenFoodFactsProduct, at now: Date, in db: Database) throws {
        try cachedProducts.filter(Column("barcode") == product.barcode.digits).deleteAll(db)
        let row = StoredFoodRow(product, id: UUID(), createdAt: now)
        try row.insert(db)
        for (position, measure) in [product.serving, product.package].compactMap(\.self).enumerated() {
            try StoredFoodMeasureRow(storedFoodId: row.id, position: position, name: measure.name, grams: measure.grams)
                .insert(db)
        }
    }

    static var cachedProducts: QueryInterfaceRequest<StoredFoodRow> {
        StoredFoodRow.filter(Column("source") == FoodSource.openFoodFacts.rawValue)
    }
}
