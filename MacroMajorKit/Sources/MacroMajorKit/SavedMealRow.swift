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
