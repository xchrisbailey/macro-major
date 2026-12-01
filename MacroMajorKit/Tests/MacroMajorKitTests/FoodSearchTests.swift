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

    @Test func historyRanksPrefixMatchesFirstThenShorterNames() async throws {
        for id in [100005, 100002, 100006, 2000001] {
            try await log(id)
        }

        let history = try await search.results(for: "banana").history

        #expect(history.map(\.name) == [
            "Bananas, raw",
            "Banana chips, dried",
            "Pie, banana cream",
            "Bread, banana, prepared from recipe, made with margarine",
        ])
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

        let history = try await search.results(for: "banana").history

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
