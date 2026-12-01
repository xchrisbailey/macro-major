import Foundation
import MacroMajorKit
import Testing

/// Saving groups of Foods and Portions as Saved meals and logging them into a Meal.
struct SavedMealTests {
    let clock = TestClock("2026-12-01T08:15:00-05:00")
    let logbook: Logbook
    let banana: Food
    let hummus: Food

    init() async throws {
        logbook = try Logbook.fixture(clock: clock)
        let genericFoods = try GenericFoodsFixture.build()
        banana = try #require(await genericFoods.food(for: .generic(2000001)))
        hummus = try #require(await genericFoods.food(for: .generic(2000002)))
    }

    var today: Day { logbook.today }

    // MARK: - Saving

    @Test func savesAMealFromScratch() throws {
        let saved = try logbook.createSavedMeal(
            named: "  Usual breakfast ",
            items: [
                SavedMeal.Item(food: banana, portion: .grams(120)),
                SavedMeal.Item(food: hummus, portion: .ounces(1)),
            ]
        )

        #expect(saved.name == "Usual breakfast")
        #expect(saved.items.map(\.name) == [banana.name, hummus.name])
        #expect(saved.items.map(\.portion) == [.grams(120), .ounces(1)])
        #expect(saved.items[0].nutrition.macros.calories.isClose(to: 117))
        #expect(try logbook.savedMeals() == [saved])
    }

    @Test func savesALoggedMealWithItsPortionsAndKeptNutrition() throws {
        let tablespoon = Measure(name: "tablespoon", grams: 15)
        let hummusEntry = try logbook.log(hummus, portion: .measure(tablespoon, count: 2), to: .lunch, on: today)
        let quickAdd = try logbook.quickAdd(Macros(calories: 180, protein: 4, carbs: 22, fat: 9), name: "Pita", to: .lunch, on: today)
        try logbook.log(banana, portion: .grams(100), to: .snacks, on: today)

        let lunch = try logbook.summary(for: today).entries(in: .lunch)

        let saved = try logbook.createSavedMeal(named: "Hummus plate", items: lunch.map(SavedMeal.Item.init))

        #expect(saved.items.map(\.food) == [hummus.reference, nil])
        #expect(saved.items.map(\.name) == [hummus.name, "Pita"])
        #expect(saved.items.map(\.portion) == [.measure(tablespoon, count: 2), nil])
        #expect(saved.items.map(\.nutrition) == [hummusEntry.nutrition, quickAdd.nutrition])
        #expect(try logbook.savedMeals() == [saved])
    }

    @Test func savingWithoutANameOrEdibleItemsIsRejected() throws {
        #expect(throws: LogbookError.invalidSavedMeal) {
            try logbook.createSavedMeal(named: "Nothing", items: [])
        }
        #expect(throws: LogbookError.invalidSavedMeal) {
            try logbook.createSavedMeal(named: " ", items: [SavedMeal.Item(food: banana, portion: .grams(100))])
        }
        #expect(throws: LogbookError.invalidSavedMeal) {
            try logbook.createSavedMeal(named: "Banana", items: [SavedMeal.Item(food: banana, portion: .grams(0))])
        }
        #expect(try logbook.savedMeals().isEmpty)
    }

    // MARK: - Changing

    @Test func editingASavedMealLeavesWhatWasLoggedFromIt() throws {
        let saved = try logbook.createSavedMeal(named: "Banana", items: [SavedMeal.Item(food: banana, portion: .grams(100))])
        let logged = try logbook.log(saved, to: .breakfast, on: today)
        var edited = saved
        edited.name = "Banana and hummus"
        edited.items.append(SavedMeal.Item(food: hummus, portion: .grams(30)))

        try logbook.updateSavedMeal(edited)

        #expect(try logbook.savedMeals() == [edited])
        #expect(try logbook.summary(for: today).entries(in: .breakfast) == logged)
    }

    @Test func deletingASavedMealKeepsItsLogEntries() throws {
        let saved = try logbook.createSavedMeal(named: "Banana", items: [SavedMeal.Item(food: banana, portion: .grams(100))])
        let logged = try logbook.log(saved, to: .breakfast, on: today)

        try logbook.deleteSavedMeal(id: saved.id)

        #expect(try logbook.savedMeals().isEmpty)
        #expect(try logbook.summary(for: today).entries(in: .breakfast) == logged)
        #expect(throws: LogbookError.savedMealNotFound) {
            try logbook.updateSavedMeal(saved)
        }
    }

    @Test func savedMealsAreListedByName() throws {
        let item = SavedMeal.Item(food: banana, portion: .grams(100))
        try logbook.createSavedMeal(named: "smoothie", items: [item])
        try logbook.createSavedMeal(named: "Breakfast 10", items: [item])
        try logbook.createSavedMeal(named: "Breakfast 2", items: [item])

        #expect(try logbook.savedMeals().map(\.name) == ["Breakfast 2", "Breakfast 10", "smoothie"])
    }

    // MARK: - Logging

    @Test func loggingCreatesOneLogEntryPerItemInTheChosenMealAndDay() throws {
        let saved = try logbook.createSavedMeal(
            named: "Usual breakfast",
            items: [
                SavedMeal.Item(food: banana, portion: .grams(120)),
                SavedMeal.Item(food: hummus, portion: .grams(30)),
            ]
        )
        let tomorrow = today.adding(days: 1, calendar: testCalendar)

        let entries = try logbook.log(saved, to: .snacks, on: tomorrow)

        #expect(entries.map(\.food) == [banana.reference, hummus.reference])
        #expect(entries.map(\.portion) == [.grams(120), .grams(30)])
        #expect(entries.allSatisfy { $0.meal == .snacks && $0.day == tomorrow })
        let summary = try logbook.summary(for: tomorrow)
        #expect(summary.entries(in: .snacks) == entries)
        // 120 g banana at 97.5 kcal + 30 g hummus at 229 kcal per 100 g.
        #expect(summary.totals.calories.isClose(to: 117 + 68.7))
        #expect(try logbook.summary(for: today).totals == .zero)
    }

    @Test func loggingTwiceLogsTwice() throws {
        let saved = try logbook.createSavedMeal(named: "Banana", items: [SavedMeal.Item(food: banana, portion: .grams(100))])

        try logbook.log(saved, to: .breakfast, on: today)
        try logbook.log(saved, to: .breakfast, on: today)

        #expect(try logbook.summary(for: today).entries(in: .breakfast).count == 2)
    }

    @Test func adjustedAndDroppedItemsDontChangeTheSavedMeal() throws {
        let saved = try logbook.createSavedMeal(
            named: "Usual breakfast",
            items: [
                SavedMeal.Item(food: banana, portion: .grams(120)),
                SavedMeal.Item(food: hummus, portion: .grams(30)),
            ]
        )
        var adjusted = saved
        adjusted.items = [try #require(saved.items[0].adjusted(to: .grams(60)))]

        let entries = try logbook.log(adjusted, to: .breakfast, on: today)

        #expect(entries.map(\.portion) == [.grams(60)])
        #expect(entries[0].nutrition.macros.calories.isClose(to: 58.5))
        #expect(try logbook.savedMeals() == [saved])
    }

    @Test func aQuickAddItemCantBeAdjusted() throws {
        let item = SavedMeal.Item(try logbook.quickAdd(Macros(calories: 200, protein: 0, carbs: 50, fat: 0), to: .lunch, on: today))

        #expect(item.adjusted(to: .grams(50)) == nil)
    }

    // MARK: - Search

    @Test func searchFindsSavedMealsFirstRankedLikeFoods() async throws {
        let item = SavedMeal.Item(food: banana, portion: .grams(100))
        try logbook.createSavedMeal(named: "Weekend banana pancakes", items: [item])
        try logbook.createSavedMeal(named: "Banana smoothie", items: [item])
        try logbook.createSavedMeal(named: "Banana", items: [item])
        try logbook.createSavedMeal(named: "Oats", items: [item])
        let search = FoodSearch(logbook: logbook, genericFoods: try GenericFoodsFixture.build())

        let results = try await search.results(for: "banana")

        #expect(results.savedMeals.map(\.name) == ["Banana", "Banana smoothie", "Weekend banana pancakes"])
        #expect(results.genericFoods.map(\.name).first == "Banana chips, dried")
        #expect(!results.isEmpty)
    }

    @Test func searchFindsSavedMealsWithoutGenericFoods() async throws {
        try logbook.createSavedMeal(named: "Café lunch", items: [SavedMeal.Item(food: hummus, portion: .grams(50))])
        let search = FoodSearch(logbook: logbook, genericFoods: nil)

        let results = try await search.results(for: "cafe")

        #expect(results.savedMeals.map(\.name) == ["Café lunch"])
        #expect(!results.isEmpty)
    }

    @Test func loggingWithEveryItemDroppedIsRejected() throws {
        var saved = try logbook.createSavedMeal(named: "Banana", items: [SavedMeal.Item(food: banana, portion: .grams(100))])
        saved.items = []

        #expect(throws: LogbookError.invalidSavedMeal) {
            try logbook.log(saved, to: .breakfast, on: today)
        }
        #expect(try logbook.summary(for: today).totals == .zero)
    }
}
