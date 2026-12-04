import Foundation
import GRDB

extension Logbook {
    /// Changes a Log entry's Portion, a Quick add's calories and Macros, or the entry's Meal
    /// or Day; `nil` leaves that part as it is.
    ///
    /// A new Portion rescales the nutrition the entry kept (ADR 0003) rather than reading the
    /// Food again, so fixing a weight never pulls in revised Food data. New `macros` replace a
    /// Quick add's nutrition, checked as when it was added.
    @discardableResult
    public func updateLogEntry(
        _ id: LogEntry.ID,
        portion: Portion? = nil,
        macros: Macros? = nil,
        meal: Meal? = nil,
        day: Day? = nil
    ) throws -> LogEntry {
        try database.writer.write { db in
            guard var entry = try LogEntryRow.fetchOne(db, id: id)?.logEntry() else {
                throw LogbookError.logEntryNotFound
            }
            if let portion {
                guard !entry.isQuickAdd else { throw LogbookError.quickAddHasNoPortion }
                guard let nutrition = entry.nutrition(for: portion) else { throw LogbookError.invalidPortion }
                entry.portion = portion
                entry.nutrition = nutrition
            }
            if let macros {
                guard entry.isQuickAdd else { throw LogbookError.notAQuickAdd }
                guard macros.isValidAmount, macros != .zero else { throw LogbookError.invalidQuickAdd }
                entry.nutrition = Nutrition(macros: macros)
            }
            if let meal { entry.meal = meal }
            if let day { entry.day = day }
            try LogEntryRow(entry).update(db)
            return entry
        }
    }

    /// Deletes the Log entry; deleting one that's already gone does nothing.
    public func deleteLogEntry(id: LogEntry.ID) throws {
        try database.writer.write { db in
            _ = try LogEntryRow.deleteOne(db, id: id)
        }
    }

    /// Duplicates `meal`'s Log entries on `day` onto `targetDay`, into `targetMeal` (the same
    /// Meal by default). The copies keep the originals' Food, Portion and nutrition.
    @discardableResult
    public func copyMeal(_ meal: Meal, from day: Day, to targetDay: Day, meal targetMeal: Meal? = nil) throws -> [LogEntry] {
        try copyEntries(from: day, to: targetDay) { entry in
            entry.meal == meal ? targetMeal ?? meal : nil
        }
    }

    /// Duplicates every Log entry on `day` onto `targetDay`, each into the same Meal.
    @discardableResult
    public func copyDay(_ day: Day, to targetDay: Day) throws -> [LogEntry] {
        try copyEntries(from: day, to: targetDay) { $0.meal }
    }

    /// Logs `entry` again as a new Log entry with the same Food and Portion.
    ///
    /// Pass the Food as it is now (from `FoodSearch.currentFood(for:)`) to log it with current
    /// data, as the search's history does. Without it, or for a Quick add, the new entry
    /// copies the nutrition `entry` kept.
    @discardableResult
    public func logAgain(_ entry: LogEntry, as currentFood: Food? = nil, to meal: Meal, on day: Day) throws -> LogEntry {
        var again = entry.copy(to: day, meal: meal, loggedAt: now())
        if let currentFood, currentFood.reference == entry.food, let portion = entry.portion, portion.isValidAmount {
            again.name = currentFood.name
            again.nutrition = currentFood.nutrition(for: portion)
        }
        try database.writer.write { db in
            try LogEntryRow(again).insert(db)
        }
        return again
    }

    /// Inserts a copy of each of `day`'s Log entries that `targetMeal` places, in logged order.
    private func copyEntries(from day: Day, to targetDay: Day, into targetMeal: (LogEntry) -> Meal?) throws -> [LogEntry] {
        let loggedAt = now()
        return try database.writer.write { db in
            let originals = try Self.entries(on: day, in: db)
            let copies = originals.compactMap { entry in
                targetMeal(entry).map { entry.copy(to: targetDay, meal: $0, loggedAt: loggedAt) }
            }
            for copy in copies {
                try LogEntryRow(copy).insert(db)
            }
            return copies
        }
    }
}

extension LogEntry {
    /// This entry's nutrition at another Portion, scaled from what it kept; `nil` for a Quick
    /// add or a Portion nobody could have eaten.
    public func nutrition(for newPortion: Portion) -> Nutrition? {
        guard let portion, portion.isValidAmount, newPortion.isValidAmount else { return nil }
        return nutrition.scaled(by: newPortion.grams / portion.grams)
    }

    func copy(to day: Day, meal: Meal, loggedAt: Date) -> LogEntry {
        LogEntry(
            id: UUID(),
            day: day,
            meal: meal,
            food: food,
            portion: portion,
            name: name,
            nutrition: nutrition,
            loggedAt: loggedAt
        )
    }
}

extension FoodSearch {
    /// The Food `entry` was logged from, as it is now, or `nil` for a Quick add or a Food
    /// that can no longer be found.
    public func currentFood(for entry: LogEntry) async throws -> Food? {
        guard let reference = entry.food else { return nil }
        switch reference.source {
        case .generic:
            return try await genericFoods?.food(for: reference)
        case .custom:
            // `nil` once deleted, so the entry's kept nutrition is used.
            return try logbook.customFood(for: reference)?.food
        case .recipe:
            // `nil` once deleted, so the entry's kept nutrition is used.
            return try logbook.recipe(for: reference)?.food
        case .openFoodFacts:
            return try logbook.cachedProduct(for: reference)
        case .branded:
            return try await brandedFoods?.food(for: reference)
        }
    }
}
