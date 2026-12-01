import Foundation
import GRDB

extension Logbook {
    /// Saves a new Custom food. Its name and Measure names are trimmed.
    @discardableResult
    public func createCustomFood(_ customFood: CustomFood) throws -> CustomFood {
        let food = try customFood.validated()
        let now = now()
        try database.writer.write { db in
            try StoredFoodRow(food, createdAt: now, updatedAt: now).insert(db)
            try Self.insertMeasures(of: food, in: db)
        }
        return food
    }

    /// Replaces a Custom food's name, nutrition and Measures. Log entries already made from it
    /// keep the nutrition they had (ADR 0003); only new ones use the edit.
    @discardableResult
    public func updateCustomFood(_ customFood: CustomFood) throws -> CustomFood {
        let food = try customFood.validated()
        let now = now()
        try database.writer.write { db in
            guard let existing = try Self.liveCustomFoods.filter(Self.storedFoodID(food.id)).fetchOne(db) else {
                throw CustomFoodError.notFound
            }
            try StoredFoodRow(food, createdAt: existing.createdAt, updatedAt: now).update(db)
            try StoredFoodMeasureRow.filter(Column("storedFoodId") == food.id.uuidString.lowercased()).deleteAll(db)
            try Self.insertMeasures(of: food, in: db)
        }
        return food
    }

    /// Removes a Custom food from search. Log entries made from it still show what was eaten.
    public func deleteCustomFood(id: UUID) throws {
        let now = now()
        try database.writer.write { db in
            guard var row = try Self.liveCustomFoods.filter(Self.storedFoodID(id)).fetchOne(db) else {
                throw CustomFoodError.notFound
            }
            row.deletedAt = now
            row.updatedAt = now
            try row.update(db)
        }
    }

    /// The Custom food with `id`, or `nil` if there isn't one or it was deleted.
    public func customFood(id: UUID) throws -> CustomFood? {
        try database.writer.read { db in
            try Self.liveCustomFoods
                .filter(Self.storedFoodID(id))
                .including(all: StoredFoodRow.measures)
                .asRequest(of: StoredFoodInfo.self)
                .fetchOne(db)?
                .customFood()
        }
    }

    /// The Custom food a Food from search or the log refers to, for editing it.
    public func customFood(for reference: FoodReference) throws -> CustomFood? {
        guard reference.source == .custom, let id = UUID(uuidString: reference.identifier) else { return nil }
        return try customFood(id: id)
    }

    /// Custom foods the user hasn't deleted.
    static var liveCustomFoods: QueryInterfaceRequest<StoredFoodRow> {
        StoredFoodRow
            .filter(Column("source") == FoodSource.custom.rawValue)
            .filter(Column("deletedAt") == nil)
    }

    /// UUIDs are stored as lowercase text; GRDB's default UUID value is a blob, so compare
    /// against the text explicitly.
    private static func storedFoodID(_ id: UUID) -> SQLExpression {
        Column("id") == id.uuidString.lowercased()
    }

    private static func insertMeasures(of food: CustomFood, in db: Database) throws {
        for (position, measure) in food.measures.enumerated() {
            try StoredFoodMeasureRow(storedFoodId: food.id, position: position, name: measure.name, grams: measure.grams)
                .insert(db)
        }
    }
}
