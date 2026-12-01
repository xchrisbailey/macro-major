import Foundation
import MacroMajorKit
import SQLite3
import Testing

struct PersistenceTests {
    @Test func logAndTargetsSurviveReopeningTheDatabase() throws {
        let directory = URL.temporaryDirectory.appending(path: "MacroMajorKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "user.sqlite")
        let clock = TestClock("2026-12-01T12:00:00-05:00")
        let targets = Targets(calories: 2200, protein: 160, carbs: 220, fat: 70)

        let entry: LogEntry
        do {
            let logbook = try Logbook.fixture(clock: clock, database: .open(at: url))
            try logbook.setTargets(targets, from: logbook.today)
            entry = try logbook.quickAdd(
                Macros(calories: 650, protein: 40, carbs: 55, fat: 28),
                name: "Burrito bowl",
                to: .lunch,
                on: logbook.today
            )
        }

        let reopened = try Logbook.fixture(clock: clock, database: .open(at: url))
        let summary = try reopened.summary(for: reopened.today)
        #expect(summary.entries(in: .lunch) == [entry])
        #expect(summary.targets == targets)
    }

    /// Ids are stored as lowercase text so Apple Health sync identifiers, CSV export and a
    /// future iCloud sync all see the same string as `UUID.uuidString.lowercased()` (ADR 0002).
    @Test func everyUserTableStoresIdsAsLowercaseText() throws {
        let directory = URL.temporaryDirectory.appending(path: "MacroMajorKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "user.sqlite")
        let clock = TestClock("2026-12-01T12:00:00-05:00")

        let entry: LogEntry
        let weighIn: WeighIn
        let customFood: CustomFood
        let savedMeal: SavedMeal
        let recipe: Recipe
        do {
            let logbook = try Logbook.fixture(clock: clock, database: .open(at: url))
            try logbook.setTargets(Targets(calories: 2200, protein: 160, carbs: 220, fat: 70), from: logbook.today)
            entry = try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), to: .lunch, on: logbook.today)
            weighIn = try logbook.logWeighIn(Measurement(value: 80, unit: .kilograms), at: clock.now)
            try logbook.markDay(logbook.today, as: .incomplete)
            // Set up two weeks back (after the Weigh-in, so setup doesn't add one) and
            // answer today's Check-in, which is held for lack of data.
            clock.set("2026-11-17T12:00:00-05:00")
            try logbook.completeSetup(.worked)
            clock.set("2026-12-01T12:00:00-05:00")
            guard case .due(let checkIn) = try logbook.checkInStatus() else {
                Issue.record("Expected a Check-in due")
                return
            }
            try logbook.decline(checkIn)
            customFood = try logbook.createCustomFood(CustomFood(
                name: "Protein bar",
                basis: .serving(Measure(name: "bar", grams: 60)),
                nutrition: Nutrition(macros: Macros(calories: 240, protein: 20, carbs: 24, fat: 9))
            ))
            savedMeal = try logbook.createSavedMeal(
                named: "Usual lunch",
                items: [SavedMeal.Item(quickAdd: Macros(calories: 500, protein: 30, carbs: 50, fat: 20))]
            )
            recipe = try logbook.createRecipe(Recipe(
                name: "Bar halves",
                ingredients: [RecipeIngredient(food: customFood.food, portion: .grams(60))],
                yield: .servings(2)
            ))
        }

        let savedMealID = RawID(type: "text", value: savedMeal.id.uuidString.lowercased())
        #expect(try rawIDs(in: "savedMeal", at: url) == [savedMealID])
        #expect(try rawIDs(in: "savedMealItem", at: url) == [.init(type: "text", value: savedMeal.items[0].id.uuidString.lowercased())])
        #expect(try rawIDs(in: "savedMealItem", column: "savedMealId", at: url) == [savedMealID])
        let entryID = RawID(type: "text", value: entry.id.uuidString.lowercased())
        let weighInID = RawID(type: "text", value: weighIn.id.uuidString.lowercased())
        #expect(try rawIDs(in: "logEntry", at: url) == [entryID])
        #expect(try rawIDs(in: "weighIn", at: url) == [weighInID])
        // Health sync triggers copy ids from the source tables, so they must match them exactly.
        #expect(try Set(rawIDs(in: "healthSync", at: url)) == [entryID, weighInID])
        #expect(try rawIDs(in: "storedFood", at: url) == [.init(type: "text", value: customFood.id.uuidString.lowercased())])
        #expect(try rawIDs(in: "recipe", at: url) == [.init(type: "text", value: recipe.id.uuidString.lowercased())])
        #expect(try rawIDs(in: "recipeIngredient", column: "recipeId", at: url) == [.init(type: "text", value: recipe.id.uuidString.lowercased())])
        for table in ["targets", "dayMark", "checkIn"] {
            let ids = try rawIDs(in: table, at: url)
            #expect(!ids.isEmpty, "\(table)")
            for id in ids {
                #expect(id.type == "text", "\(table)")
                #expect(id.value == id.value.lowercased(), "\(table)")
                #expect(UUID(uuidString: id.value) != nil, "\(table)")
            }
        }
    }

    private struct RawID: Hashable {
        let type: String
        let value: String
    }

    /// Reads ids with the system SQLite library rather than GRDB, so the check sees exactly
    /// what is on disk and can't be masked by GRDB decoding blobs and text alike.
    private func rawIDs(in table: String, column: String = "id", at url: URL) throws -> [RawID] {
        var handle: OpaquePointer?
        guard sqlite3_open_v2(url.path, &handle, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            throw RawSQLiteError()
        }
        defer { sqlite3_close(handle) }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, "SELECT typeof(\(column)), CAST(\(column) AS TEXT) FROM \(table)", -1, &statement, nil) == SQLITE_OK else {
            throw RawSQLiteError()
        }
        defer { sqlite3_finalize(statement) }
        var ids: [RawID] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            ids.append(RawID(
                type: String(cString: sqlite3_column_text(statement, 0)),
                value: String(cString: sqlite3_column_text(statement, 1))
            ))
        }
        return ids
    }

    private struct RawSQLiteError: Error {}
}

struct SummaryUpdatesTests {
    @Test func summaryUpdatesFollowNewLogEntries() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        var updates = logbook.summaryUpdates(for: logbook.today).makeAsyncIterator()

        #expect(try await updates.next()?.totals == .zero)

        try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), to: .lunch, on: logbook.today)
        #expect(try await updates.next()?.totals == Macros(calories: 650, protein: 40, carbs: 55, fat: 28))
    }
}
