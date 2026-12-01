import Foundation
import GRDB

struct SavedMealRow: Codable, Identifiable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "savedMeal"
    // GRDB reads this function, not a static property of the same name.
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy { .lowercaseString }

    var id: UUID
    var name: String
    var createdAt: Date

    /// Saved meals live in their own migration so the tables can be added without touching
    /// the Log entry schema.
    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("savedMeals") { db in
            try db.create(table: databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("createdAt", .datetime).notNull()
            }
            // Keyed within its Saved meal, so the same item can be saved in more than one.
            try db.create(table: SavedMealItemRow.databaseTableName) { t in
                t.primaryKey {
                    t.belongsTo(databaseTableName, onDelete: .cascade)
                    t.column("id", .text)
                }
                t.column("position", .integer).notNull()
                t.column("foodSource", .text)
                t.column("foodIdentifier", .text)
                t.column("name", .text)
                t.column("portionKind", .text)
                t.column("portionAmount", .double)
                t.column("portionMeasureName", .text)
                t.column("portionMeasureGrams", .double)
                t.column("calories", .double).notNull()
                t.column("protein", .double).notNull()
                t.column("carbs", .double).notNull()
                t.column("fat", .double).notNull()
                t.column("fiber", .double)
                t.column("sugar", .double)
                t.column("sodium", .double)
                t.column("saturatedFat", .double)
            }
        }
    }

    /// Every Saved meal with its items, in name order.
    static func savedMeals(in db: Database) throws -> [SavedMeal] {
        let items = try Dictionary(grouping: SavedMealItemRow.order(Column("position")).fetchAll(db), by: \.savedMealId)
        return try SavedMealRow.fetchAll(db)
            .map { row in try row.savedMeal(items: items[row.id] ?? []) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func savedMeal(id: UUID, in db: Database) throws -> SavedMeal? {
        guard let row = try SavedMealRow.fetchOne(db, id: id) else { return nil }
        let items = try SavedMealItemRow
            .filter(Column("savedMealId") == id.uuidString.lowercased())
            .order(Column("position"))
            .fetchAll(db)
        return try row.savedMeal(items: items)
    }

    /// Replaces the Saved meal's stored name and items with `savedMeal`'s.
    static func save(_ savedMeal: SavedMeal, createdAt: Date, in db: Database) throws {
        try SavedMealRow(id: savedMeal.id, name: savedMeal.name, createdAt: createdAt).save(db)
        try SavedMealItemRow.filter(Column("savedMealId") == savedMeal.id.uuidString.lowercased()).deleteAll(db)
        for (position, item) in savedMeal.items.enumerated() {
            try SavedMealItemRow(item, savedMealId: savedMeal.id, position: position).insert(db)
        }
    }

    private func savedMeal(items: [SavedMealItemRow]) throws -> SavedMeal {
        try SavedMeal(id: id, name: name, items: items.map { try $0.item() })
    }
}

struct SavedMealItemRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "savedMealItem"
    // GRDB reads this function, not a static property of the same name.
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy { .lowercaseString }

    var id: UUID
    var savedMealId: UUID
    var position: Int
    var foodSource: String?
    var foodIdentifier: String?
    var name: String?
    var portionKind: String?
    var portionAmount: Double?
    var portionMeasureName: String?
    var portionMeasureGrams: Double?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double?
    var sugar: Double?
    var sodium: Double?
    var saturatedFat: Double?

    init(_ item: SavedMeal.Item, savedMealId: UUID, position: Int) {
        id = item.id
        self.savedMealId = savedMealId
        self.position = position
        foodSource = item.food?.source.rawValue
        foodIdentifier = item.food?.identifier
        let portion = item.portion.map(PortionColumns.init)
        portionKind = portion?.kind
        portionAmount = portion?.amount
        portionMeasureName = portion?.measure?.name
        portionMeasureGrams = portion?.measure?.grams
        name = item.name
        calories = item.nutrition.macros.calories
        protein = item.nutrition.macros.protein
        carbs = item.nutrition.macros.carbs
        fat = item.nutrition.macros.fat
        fiber = item.nutrition.fiber
        sugar = item.nutrition.sugar
        sodium = item.nutrition.sodium
        saturatedFat = item.nutrition.saturatedFat
    }

    func item() throws -> SavedMeal.Item {
        var food: FoodReference?
        if let foodSource, let foodIdentifier {
            guard let source = FoodSource(rawValue: foodSource) else {
                throw CorruptRowError(table: Self.databaseTableName, id: id)
            }
            food = FoodReference(source: source, identifier: foodIdentifier)
        }
        var portion: Portion?
        if let portionKind, let portionAmount {
            let measure = portionMeasureName.flatMap { name in
                portionMeasureGrams.map { Measure(name: name, grams: $0) }
            }
            guard let stored = PortionColumns(kind: portionKind, amount: portionAmount, measure: measure).portion else {
                throw CorruptRowError(table: Self.databaseTableName, id: id)
            }
            portion = stored
        }
        return SavedMeal.Item(
            id: id,
            food: food,
            name: name,
            portion: portion,
            nutrition: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            )
        )
    }
}
