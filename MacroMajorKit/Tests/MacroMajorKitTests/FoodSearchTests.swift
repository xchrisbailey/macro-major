import Foundation
import MacroMajorKit
import Testing

struct FoodSearchTests {
    let logbook: Logbook
    let generic: GenericFoodsDatabase
    let search: FoodSearch

    init() throws {
        logbook = try .fixture(now: "2026-12-01T12:00:00-05:00")
        generic = try GenericFoodsFixture.build()
        search = FoodSearch(logbook: logbook, genericFoods: generic)
    }

    private func log(_ fdcID: Int, times: Int = 1) async throws {
        let food = try #require(await generic.food(for: .generic(fdcID)))
        for _ in 0..<times {
            try logbook.log(food, portion: .grams(100), to: .snacks, on: logbook.today)
        }
    }

    @Test func historyComesBeforeGenericFoodsWithoutRepeatingThem() async throws {
        try await log(100002)

        let results = try await search.results(for: "banan")

        #expect(results.history.map(\.name) == ["Banana chips, dried"])
        #expect(results.genericFoods.map(\.name) == [
            "Bananas, raw",
            "Bananas, raw, ripe",
            "Pie, banana cream",
            "Babyfood, fruit, bananas with tapioca",
            "Bread, banana, prepared from recipe, made with margarine",
        ])
    }

    @Test func historyRanksPrefixMatchesFirstWholeWordsFirstThenShorterNames() async throws {
        for id in [100005, 100002, 100006, 2000001, 100003] {
            try await log(id)
        }

        let history = try await search.results(for: "banana").history

        #expect(history.map(\.name) == [
            // A plural counts as the whole word, so the shorter "Bananas, raw" leads.
            "Bananas, raw",
            "Banana chips, dried",
            "Pie, banana cream",
            "Babyfood, fruit, bananas with tapioca",
            "Bread, banana, prepared from recipe, made with margarine",
        ])
    }

    @Test func bananaFindsTheFruitBeforeBananaProducts() async throws {
        let generic = try await search.results(for: "banana").genericFoods

        #expect(generic.map(\.name) == [
            "Bananas, raw",
            "Bananas, raw, ripe",
            "Banana chips, dried",
            "Pie, banana cream",
            "Babyfood, fruit, bananas with tapioca",
            "Bread, banana, prepared from recipe, made with margarine",
        ])
    }

    @Test func eggRanksEggsAndEggWhitesAboveEggnog() async throws {
        for name in ["Eggnog", "Egg whites, liquid", "Eggs, whole, raw", "Eggplant, raw"] {
            try logbook.createCustomFood(CustomFood(
                name: name,
                basis: .per100Grams,
                nutrition: Nutrition(macros: Macros(calories: 100, protein: 5, carbs: 5, fat: 5))
            ))
        }

        let history = try await search.results(for: "egg").history

        #expect(history.map(\.name) == ["Eggs, whole, raw", "Egg whites, liquid", "Eggnog", "Eggplant, raw"])
    }

    @Test func salmonRanksSalmonAboveSalmonberries() async throws {
        for name in ["Salmonberries, raw", "Salmon, raw", "Fish, salmon, smoked"] {
            try logbook.createCustomFood(CustomFood(
                name: name,
                basis: .per100Grams,
                nutrition: Nutrition(macros: Macros(calories: 100, protein: 5, carbs: 5, fat: 5))
            ))
        }

        let history = try await search.results(for: "salmon").history

        #expect(history.map(\.name) == ["Salmon, raw", "Salmonberries, raw", "Fish, salmon, smoked"])
    }

    @Test func anExactNameBeatsAPrefixMatchLoggedMoreOften() async throws {
        try await log(100007, times: 3)
        try await log(2000001)

        let history = try await search.results(for: "bananas raw").history

        #expect(history.map(\.name) == ["Bananas, raw", "Bananas, raw, ripe"])
    }

    @Test func foodsLoggedMoreOftenRankHigherWithinAMatchTier() async throws {
        try await log(2000001)
        try await log(100002, times: 3)

        let history = try await search.results(for: "banan").history

        #expect(history.map(\.name) == ["Banana chips, dried", "Bananas, raw"])
    }

    @Test func quickAddsAreNotHistory() async throws {
        try logbook.quickAdd(Macros(calories: 300, protein: 5, carbs: 50, fat: 9), name: "Banana bread", to: .snacks, on: logbook.today)

        #expect(try await search.results(for: "banana").history.isEmpty)
    }

    @Test func matchesIgnoreCaseAndDiacritics() async throws {
        #expect(try await search.results(for: "CREME fra").genericFoods.map(\.name) == ["Crème fraîche"])
    }

    @Test func blankQueriesFindNothing() async throws {
        try await log(2000001)

        #expect(try await search.results(for: "").isEmpty)
        #expect(try await search.results(for: "  , ").isEmpty)
    }

    @Test func historyStillWorksWithoutTheGenericFoodsDatabase() async throws {
        try await log(2000002)
        let withoutGeneric = FoodSearch(logbook: logbook, genericFoods: nil)

        let results = try await withoutGeneric.results(for: "humm")

        #expect(results.history.map(\.name) == ["Hummus, commercial"])
        #expect(results.history.first?.nutritionPer100Grams.macros.calories == 229)
        #expect(results.genericFoods.isEmpty)
    }
}

struct BrandedFoodSearchTests {
    let logbook: Logbook
    let branded: BrandedFoodsIndex
    let search: FoodSearch

    init() throws {
        logbook = try .fixture(now: "2026-12-01T12:00:00-05:00")
        branded = try BrandedFoodsFixture.build()
        search = try FoodSearch(logbook: logbook, genericFoods: GenericFoodsFixture.build(), brandedFoods: branded)
    }

    @Test func brandedFoodsComeAfterHistoryAndGenericFoods() async throws {
        let generic = try #require(await search.results(for: "hummus").genericFoods.first)
        try logbook.log(generic, portion: .grams(30), to: .lunch, on: logbook.today)

        let results = try await search.results(for: "humm")

        #expect(results.history.map(\.name) == ["Hummus, commercial"])
        #expect(results.genericFoods.isEmpty)
        #expect(results.brandedFoods.map(\.name) == ["Hummus, Classic (Sabra)"])
    }

    @Test func aLoggedBrandedFoodMovesToHistoryAsItIsNow() async throws {
        let yogurt = try #require(await branded.food(for: .branded("0818290010001")))
        try logbook.log(yogurt, portion: .measure(yogurt.measures[0], count: 1), to: .breakfast, on: logbook.today)

        let results = try await search.results(for: "greek")

        #expect(results.history == [yogurt])
        #expect(results.brandedFoods.isEmpty)
        let entry = try #require(logbook.summary(for: logbook.today).entries(in: .breakfast).first)
        #expect(try await search.currentFood(for: entry) == yogurt)
    }

    @Test func foodGroupsComeInTheOrderTheAppShowsThem() async throws {
        let before = try await search.results(for: "humm")
        #expect(before.foodGroups.map(\.kind) == [.genericFoods, .brandedFoods])
        #expect(before.firstFood?.name == "Hummus, commercial")

        try logbook.createCustomFood(CustomFood(
            name: "Hummus, homemade",
            basis: .per100Grams,
            nutrition: Nutrition(macros: Macros(calories: 180, protein: 8, carbs: 14, fat: 10))
        ))
        let after = try await search.results(for: "humm")

        #expect(after.foodGroups.map(\.kind) == [.history, .genericFoods, .brandedFoods])
        #expect(after.foodGroups.map { $0.foods.map(\.name) } == [
            ["Hummus, homemade"],
            ["Hummus, commercial"],
            ["Hummus, Classic (Sabra)"],
        ])
        #expect(after.firstFood?.name == "Hummus, homemade")
    }

    @Test func searchSkipsBrandedFoodsWithoutTheIndex() async throws {
        let withoutIndex = try FoodSearch(logbook: logbook, genericFoods: GenericFoodsFixture.build())

        #expect(!withoutIndex.isBrandedFoodsAvailable)
        #expect(try await withoutIndex.results(for: "humm").brandedFoods.isEmpty)
        #expect(try await withoutIndex.results(for: "humm").genericFoods.map(\.name) == ["Hummus, commercial"])
    }
}
