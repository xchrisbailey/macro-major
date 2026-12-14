import Foundation
import MacroMajorKit
import Testing

struct TurningOnHealthSyncTests {
    @Test func syncIsOffUntilTurnedOnAndTurningItOnAsksForPermission() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let store = FakeHealthStore()
        let sync = HealthSync(logbook: logbook, store: store)

        #expect(try logbook.isHealthSyncOn() == false)
        #expect(store.snapshot.authorizationRequests == 0)

        try await sync.turnOn()

        #expect(try logbook.isHealthSyncOn())
        #expect(store.snapshot.authorizationRequests == 1)
    }
}

/// 100 g of yogurt: 59 kcal, 10 g protein, 3.6 g carbs, 0.4 g fat, 3.2 g sugar, 36 mg
/// sodium, no fiber value.
private let yogurt = Food(
    reference: FoodReference(source: .generic, identifier: "170903"),
    name: "Yogurt, Greek, plain, nonfat",
    nutritionPer100Grams: Nutrition(
        macros: Macros(calories: 59, protein: 10, carbs: 3.6, fat: 0.4),
        sugar: 3.2,
        sodium: 36
    )
)

/// A Logbook with Health sync already on, on 1 December 2026 at noon in New York.
private func syncedLogbook(now: String = "2026-12-01T12:00:00-05:00") async throws -> (Logbook, HealthSync, FakeHealthStore) {
    let logbook = try Logbook.fixture(now: now)
    let store = FakeHealthStore()
    let sync = HealthSync(logbook: logbook, store: store)
    try await sync.turnOn()
    return (logbook, sync, store)
}

struct WritingLogEntriesToHealthTests {
    @Test func aLoggedFoodIsWrittenAsOneFoodWithItsKeptNutrition() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let entry = try logbook.log(yogurt, portion: .grams(200), to: .breakfast, on: logbook.today)

        try await sync.sync()

        let food = try #require(store.foods.only)
        #expect(food.syncIdentifier == entry.id.uuidString.lowercased())
        #expect(food.syncVersion == 1)
        #expect(food.name == "Yogurt, Greek, plain, nonfat")
        #expect(food.date == date("2026-12-01T12:00:00-05:00"))
        #expect(food.nutrition.macros == Macros(calories: 118, protein: 20, carbs: 7.2, fat: 0.8))
        #expect(food.nutrition.sugar == 6.4)
        #expect(food.nutrition.sodium == 72)
        #expect(food.nutrition.fiber == nil)
    }

    @Test func quickAddsAreWrittenTooUnderTheirNameOrAsQuickAdd() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), name: "Burrito bowl", to: .lunch, on: logbook.today)
        try logbook.quickAdd(Macros(calories: 180, protein: 4, carbs: 22, fat: 9.5), to: .lunch, on: logbook.today)

        try await sync.sync()

        #expect(Set(store.foods.map(\.name)) == ["Burrito bowl", "Quick add"])
        #expect(Set(store.foods.map(\.nutrition.macros.calories)) == [650, 180])
    }

    @Test func editingALogEntryReplacesItsFoodInHealth() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let entry = try logbook.log(yogurt, portion: .grams(200), to: .breakfast, on: logbook.today)
        try await sync.sync()

        try logbook.updateLogEntry(entry.id, portion: .grams(100))
        try await sync.sync()

        let food = try #require(store.foods.only)
        #expect(food.syncIdentifier == entry.id.uuidString.lowercased())
        #expect(food.syncVersion == 2)
        #expect(food.nutrition.macros == Macros(calories: 59, protein: 10, carbs: 3.6, fat: 0.4))
    }

    @Test func deletingALogEntryRemovesItsFoodFromHealth() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let entry = try logbook.log(yogurt, portion: .grams(200), to: .breakfast, on: logbook.today)
        try logbook.quickAdd(Macros(calories: 180, protein: 4, carbs: 22, fat: 9.5), to: .lunch, on: logbook.today)
        try await sync.sync()

        try logbook.deleteLogEntry(id: entry.id)
        try await sync.sync()

        #expect(store.foods.map(\.name) == ["Quick add"])
        #expect(store.snapshot.foodDeletes == [entry.id.uuidString.lowercased()])
    }

    @Test func anEntryDeletedBeforeItReachedHealthIsNeverSent() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let entry = try logbook.log(yogurt, portion: .grams(200), to: .breakfast, on: logbook.today)
        try logbook.deleteLogEntry(id: entry.id)

        try await sync.sync()

        #expect(store.snapshot.foodSaves.isEmpty)
        #expect(store.snapshot.foodDeletes.isEmpty)
    }

    @Test func anEntryLoggedForAnotherDayIsDatedAtItsMealOnThatDay() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let yesterday = logbook.today.adding(days: -1, calendar: logbook.calendar)
        let entry = try logbook.log(yogurt, portion: .grams(200), to: .dinner, on: yesterday)
        try await sync.sync()
        #expect(store.foods.only?.date == date("2026-11-30T18:30:00-05:00"))

        try logbook.updateLogEntry(entry.id, meal: .breakfast, day: logbook.today.adding(days: -2, calendar: logbook.calendar))
        try await sync.sync()

        #expect(store.foods.only?.date == date("2026-11-29T08:00:00-05:00"))
    }

    @Test func copiedEntriesAreWrittenAsTheirOwnFoods() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let yesterday = logbook.today.adding(days: -1, calendar: logbook.calendar)
        try logbook.log(yogurt, portion: .grams(200), to: .breakfast, on: yesterday)
        try logbook.quickAdd(Macros(calories: 180, protein: 4, carbs: 22, fat: 9.5), to: .lunch, on: yesterday)

        let copies = try logbook.copyDay(yesterday, to: logbook.today)
        try await sync.sync()

        #expect(store.foods.count == 4)
        #expect(Set(copies.map { $0.id.uuidString.lowercased() }).isSubset(of: store.foods.map(\.syncIdentifier)))
    }

    @Test func aFailedWriteIsRetriedOnTheNextSync() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        try logbook.log(yogurt, portion: .grams(200), to: .breakfast, on: logbook.today)
        store.failWrites(true)

        await #expect(throws: FakeHealthStore.WriteFailed.self) { try await sync.sync() }
        #expect(store.foods.isEmpty)

        store.failWrites(false)
        try await sync.sync()

        #expect(store.foods.count == 1)
    }
}

struct WritingChangesAsTheyHappenTests {
    @Test func aNewLogEntryReachesHealthWithoutAskingForASync() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let watcher = Task { await sync.writeChangesAsTheyHappen() }
        defer { watcher.cancel() }

        try logbook.quickAdd(Macros(calories: 180, protein: 4, carbs: 22, fat: 9.5), name: "Granola bar", to: .snacks, on: logbook.today)

        for _ in 0..<200 where store.foods.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(store.foods.map(\.name) == ["Granola bar"])
    }
}

struct HealthSyncOffTests {
    @Test func nothingIsWrittenWhileSyncIsOff() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let store = FakeHealthStore()
        let sync = HealthSync(logbook: logbook, store: store)
        try logbook.log(yogurt, portion: .grams(200), to: .breakfast, on: logbook.today)
        try logbook.logWeighIn(Measurement(value: 82, unit: .kilograms), at: date("2026-12-01T07:00:00-05:00"))

        try await sync.sync()

        #expect(store.snapshot.foodSaves.isEmpty)
        #expect(store.snapshot.bodyMasses.isEmpty)
    }

    @Test func turningSyncOnWritesWhatWasLoggedAndChangedWhileItWasOff() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let store = FakeHealthStore()
        let sync = HealthSync(logbook: logbook, store: store)
        try await sync.turnOn()
        let deletedWhileOff = try logbook.quickAdd(Macros(calories: 100, protein: 0, carbs: 25, fat: 0), name: "Apple", to: .snacks, on: logbook.today)
        try await sync.sync()

        try sync.turnOff()
        try logbook.log(yogurt, portion: .grams(200), to: .breakfast, on: logbook.today)
        try logbook.deleteLogEntry(id: deletedWhileOff.id)
        try await sync.sync()
        #expect(store.foods.map(\.name) == ["Apple"])

        try await sync.turnOn()
        try await sync.sync()

        #expect(store.foods.map(\.name) == ["Yogurt, Greek, plain, nonfat"])
    }
}

extension Collection {
    /// The single element, or `nil` when there are none or several.
    var only: Element? { count == 1 ? first : nil }
}

extension WritingLogEntriesToHealthTests {
    @Test func aQuickAddsExtraNutrientsAreWrittenToHealthToo() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        try logbook.quickAdd(
            Macros(calories: 650, protein: 40, carbs: 55, fat: 28),
            name: "Chili",
            to: .dinner,
            on: logbook.today,
            fiber: 9,
            sugar: 7,
            sodium: 610,
            saturatedFat: 4.5
        )

        try await sync.sync()

        let food = try #require(store.foods.only)
        #expect(food.name == "Chili")
        #expect(food.nutrition == Nutrition(macros: Macros(calories: 650, protein: 40, carbs: 55, fat: 28), fiber: 9, sugar: 7, sodium: 610, saturatedFat: 4.5))
    }
}

