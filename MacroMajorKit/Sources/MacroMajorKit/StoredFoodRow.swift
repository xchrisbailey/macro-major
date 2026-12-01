import Foundation
import GRDB

/// A Food kept in the user database: Custom foods and cached Open Food Facts products
/// (`source`), both found by `barcode` when scanned. Recipes can point at either through a
/// FoodReference.
///
/// The nutrient columns hold the values as entered: per 100 g when `servingName` is `NULL`,
/// otherwise per one serving of `servingGrams`. Rows are soft-deleted (`deletedAt`) so a
/// Recipe ingredient or a future sync can still resolve a Food the user removed; Log entries
/// never need the row (ADR 0003).
struct StoredFoodRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "storedFood"
    /// Lowercase text, so ids read the same in SQL, sync and debugging as `UUID.uuidString`.
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    static let measures = hasMany(StoredFoodMeasureRow.self, key: "measures").order(Column("position"))

    var id: UUID
    /// A `FoodSource` raw value.
    var source: String
    var name: String
    /// `SearchText(name).normalized`, for ranking with `LIKE` the way the food databases do.
    var searchName: String
    var barcode: String?
    var servingName: String?
    var servingGrams: Double?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double?
    var sugar: Double?
    var sodium: Double?
    var saturatedFat: Double?
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?

    init(_ food: CustomFood, createdAt: Date, updatedAt: Date) {
        id = food.id
        source = FoodSource.custom.rawValue
        name = food.name
        searchName = SearchText(food.name).normalized
        barcode = food.barcode
        switch food.basis {
        case .per100Grams:
            servingName = nil
            servingGrams = nil
        case .serving(let serving):
            servingName = serving.name
            servingGrams = serving.grams
        }
        calories = food.nutrition.macros.calories
        protein = food.nutrition.macros.protein
        carbs = food.nutrition.macros.carbs
        fat = food.nutrition.macros.fat
        fiber = food.nutrition.fiber
        sugar = food.nutrition.sugar
        sodium = food.nutrition.sodium
        saturatedFat = food.nutrition.saturatedFat
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        deletedAt = nil
    }

    /// A cached Open Food Facts product: values per 100 g as Open Food Facts gives them, with
    /// the label's serving and the package as Measures.
    init(_ product: OpenFoodFactsProduct, id: UUID, createdAt: Date) {
        self.id = id
        source = FoodSource.openFoodFacts.rawValue
        name = product.name
        searchName = SearchText(product.name).normalized
        barcode = product.barcode.digits
        servingName = nil
        servingGrams = nil
        let nutrition = product.nutritionPer100Grams
        calories = nutrition.macros.calories
        protein = nutrition.macros.protein
        carbs = nutrition.macros.carbs
        fat = nutrition.macros.fat
        fiber = nutrition.fiber
        sugar = nutrition.sugar
        sodium = nutrition.sodium
        saturatedFat = nutrition.saturatedFat
        self.createdAt = createdAt
        updatedAt = createdAt
        deletedAt = nil
    }

    func openFoodFactsProduct(measures: [StoredFoodMeasureRow]) throws -> OpenFoodFactsProduct {
        guard source == FoodSource.openFoodFacts.rawValue,
              servingName == nil, servingGrams == nil,
              let barcode = barcode.flatMap(Barcode.init)
        else {
            throw CorruptRowError(table: Self.databaseTableName, id: id)
        }
        let measures = measures.map { Measure(name: $0.name, grams: $0.grams) }
        return OpenFoodFactsProduct(
            barcode: barcode,
            name: name,
            nutritionPer100Grams: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            ),
            serving: measures.first { $0.name == OpenFoodFactsProduct.servingName },
            package: measures.first { $0.name == OpenFoodFactsProduct.packageName }
        )
    }

    func customFood(measures: [StoredFoodMeasureRow]) throws -> CustomFood {
        guard source == FoodSource.custom.rawValue else {
            throw CorruptRowError(table: Self.databaseTableName, id: id)
        }
        let basis: CustomFood.NutritionBasis
        switch (servingName, servingGrams) {
        case (nil, nil): basis = .per100Grams
        case (let name?, let grams?): basis = .serving(Measure(name: name, grams: grams))
        default: throw CorruptRowError(table: Self.databaseTableName, id: id)
        }
        return CustomFood(
            id: id,
            name: name,
            basis: basis,
            nutrition: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            ),
            measures: measures.map { Measure(name: $0.name, grams: $0.grams) },
            barcode: barcode
        )
    }

    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("storedFoods") { db in
            try db.create(table: databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("source", .text).notNull()
                t.column("name", .text).notNull()
                t.column("searchName", .text).notNull()
                t.column("barcode", .text).indexed()
                t.column("servingName", .text)
                t.column("servingGrams", .double)
                t.column("calories", .double).notNull()
                t.column("protein", .double).notNull()
                t.column("carbs", .double).notNull()
                t.column("fat", .double).notNull()
                t.column("fiber", .double)
                t.column("sugar", .double)
                t.column("sodium", .double)
                t.column("saturatedFat", .double)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
                t.column("deletedAt", .datetime)
            }
            try db.create(table: StoredFoodMeasureRow.databaseTableName, options: .withoutRowID) { t in
                t.column("storedFoodId", .text).notNull()
                    .references(databaseTableName, onDelete: .cascade)
                t.column("position", .integer).notNull()
                t.column("name", .text).notNull()
                t.column("grams", .double).notNull()
                t.primaryKey(["storedFoodId", "position"])
            }
        }
    }
}

/// One of a stored Food's Measures, in the order the user listed them.
struct StoredFoodMeasureRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "storedFoodMeasure"
    /// Lowercase text, so ids read the same in SQL, sync and debugging as `UUID.uuidString`.
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var storedFoodId: UUID
    var position: Int
    var name: String
    var grams: Double
}

/// A stored Food row with its Measures.
struct StoredFoodInfo: Decodable, FetchableRecord {
    var storedFood: StoredFoodRow
    var measures: [StoredFoodMeasureRow]

    func customFood() throws -> CustomFood {
        try storedFood.customFood(measures: measures)
    }

    func openFoodFactsProduct() throws -> OpenFoodFactsProduct {
        try storedFood.openFoodFactsProduct(measures: measures)
    }
}
