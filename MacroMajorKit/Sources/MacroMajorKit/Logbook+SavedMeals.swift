import Foundation
import GRDB

extension Logbook {
    /// Saves `items` as a new Saved meal called `name`.
    @discardableResult
    public func createSavedMeal(named name: String, items: [SavedMeal.Item]) throws -> SavedMeal {
        let savedMeal = try Self.validated(SavedMeal(name: name, items: items))
        let createdAt = now()
        try database.writer.write { db in
            try SavedMealRow.save(savedMeal, createdAt: createdAt, in: db)
        }
        return savedMeal
    }

    /// Saves the Log entries in `meal` on `day`, in logged order, as a new Saved meal called
    /// `name`. Each item keeps its entry's Food, Portion and nutrition; Quick adds come along
    /// as Quick adds.
    @discardableResult
    public func saveMeal(_ meal: Meal, on day: Day, named name: String) throws -> SavedMeal {
        let createdAt = now()
        return try database.writer.write { db in
            let entries = try Self.entries(on: day, in: db).filter { $0.meal == meal }
            let savedMeal = try Self.validated(SavedMeal(name: name, items: entries.map(SavedMeal.Item.init)))
            try SavedMealRow.save(savedMeal, createdAt: createdAt, in: db)
            return savedMeal
        }
    }

    /// Replaces a Saved meal's name and items with `savedMeal`'s. Log entries already logged
    /// from it don't change.
    @discardableResult
    public func updateSavedMeal(_ savedMeal: SavedMeal) throws -> SavedMeal {
        let savedMeal = try Self.validated(savedMeal)
        try database.writer.write { db in
            guard let stored = try SavedMealRow.fetchOne(db, id: savedMeal.id) else {
                throw LogbookError.savedMealNotFound
            }
            try SavedMealRow.save(savedMeal, createdAt: stored.createdAt, in: db)
        }
        return savedMeal
    }

    /// Deletes the Saved meal; Log entries logged from it stay. Deleting one that's already
    /// gone does nothing.
    public func deleteSavedMeal(id: SavedMeal.ID) throws {
        try database.writer.write { db in
            _ = try SavedMealRow.deleteOne(db, id: id)
        }
    }

    /// Logs every item of `savedMeal` as its own Log entry in `meal` on `day`, in item order.
    ///
    /// Pass a copy with items adjusted (`SavedMeal.Item.adjusted(to:)`) or removed to log a
    /// variation; the stored Saved meal doesn't change. Each entry keeps the nutrition its
    /// item kept.
    @discardableResult
    public func log(_ savedMeal: SavedMeal, to meal: Meal, on day: Day) throws -> [LogEntry] {
        guard !savedMeal.items.isEmpty, savedMeal.items.allSatisfy(\.isValid) else {
            throw LogbookError.invalidSavedMeal
        }
        let loggedAt = now()
        let entries = savedMeal.items.map { item in
            LogEntry(
                id: UUID(),
                day: day,
                meal: meal,
                food: item.food,
                portion: item.portion,
                name: item.name,
                nutrition: item.nutrition,
                loggedAt: loggedAt
            )
        }
        try database.writer.write { db in
            for entry in entries {
                try LogEntryRow(entry).insert(db)
            }
        }
        return entries
    }

    /// Every Saved meal, in name order.
    public func savedMeals() throws -> [SavedMeal] {
        try database.writer.read { db in try SavedMealRow.savedMeals(in: db) }
    }

    /// The Saved meals now, then again whenever one is created, changed or deleted.
    public func savedMealsUpdates() -> some AsyncSequence<[SavedMeal], any Error> & Sendable {
        ValueObservation
            .tracking { db in try SavedMealRow.savedMeals(in: db) }
            .removeDuplicates()
            .values(in: database.writer)
    }

    /// A trimmed name and at least one item, each of which could be logged.
    private static func validated(_ savedMeal: SavedMeal) throws -> SavedMeal {
        var savedMeal = savedMeal
        savedMeal.name = savedMeal.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !savedMeal.name.isEmpty, !savedMeal.items.isEmpty, savedMeal.items.allSatisfy(\.isValid) else {
            throw LogbookError.invalidSavedMeal
        }
        return savedMeal
    }
}
