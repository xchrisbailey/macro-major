import Foundation
import MacroMajorKit
import Testing

/// Stands in for the on-device language model: returns fixed items whatever the sentence.
private struct FakeParser: TextLogParser {
    var items: [TextLogItem]

    func items(in text: String) async throws -> [TextLogItem] { items }
}

private struct FailingParser: TextLogParser {
    struct ModelError: Error {}

    func items(in text: String) async throws -> [TextLogItem] { throw ModelError() }
}

private func item(_ name: String, _ quantity: Double = 1, _ unit: String = "", preparation: String = "", meal: Meal? = nil) -> TextLogItem {
    TextLogItem(name: name, quantity: quantity, unit: unit, preparation: preparation, meal: meal)
}

struct TextLogTests {
    let logbook: Logbook
    let generic: GenericFoodsDatabase

    init() throws {
        logbook = try .fixture(now: "2026-12-01T12:30:00-05:00")
        generic = try GenericFoodsFixture.build()
    }

    private func propose(_ items: [TextLogItem], meal: Meal = .lunch) async throws -> [ProposedLogEntry] {
        let textLog = TextLog(parser: FakeParser(items: items), search: FoodSearch(logbook: logbook, genericFoods: generic))
        return try await textLog.proposal(for: "whatever the user typed", meal: meal)
    }

    @Test func itemsAreMatchedAndCountedInTheFoodsMeasures() async throws {
        let proposal = try await propose([
            item("broccoli", 1.5, "cups", preparation: "chopped"),
            item("hummus", 2, "tbsp"),
        ])

        #expect(proposal.map(\.food?.name) == ["Broccoli, raw", "Hummus, commercial"])
        #expect(proposal.map(\.portion) == [
            .measure(Measure(name: "cup, chopped", grams: 76), count: 1.5),
            .measure(Measure(name: "tablespoon", grams: 16.95), count: 2),
        ])
        #expect(proposal.map(\.meal) == [.lunch, .lunch])
        // 2 tablespoons = 33.9 g of hummus at 229 kcal per 100 g; numbers come from the Food.
        #expect(try #require(proposal[1].nutrition).macros.calories.isClose(to: 77.631))
    }

    @Test func weightsBecomeGramsOrOunces() async throws {
        let proposal = try await propose([
            item("banana chips", 30, "g"),
            item("hummus", 2, "oz"),
            item("broccoli", 0.25, "kg"),
        ])

        #expect(proposal.map(\.portion) == [.grams(30), .ounces(2), .grams(250)])
    }

    @Test func aBareCountUsesTheFoodsEachMeasure() async throws {
        let proposal = try await propose([item("bananas", 2)])

        #expect(proposal.first?.food?.name == "Bananas, raw")
        #expect(proposal.first?.portion == .measure(Measure(name: "1 medium (7\" to 7-7/8\" long)", grams: 118), count: 2))
    }

    @Test func aBareCountPrefersAMediumOneOverOtherSizes() throws {
        let banana = Food(
            reference: FoodReference(source: .generic, identifier: "173944"),
            name: "Bananas, raw",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 89, protein: 1.1, carbs: 22.8, fat: 0.3)),
            measures: [
                Measure(name: "cup, sliced", grams: 150),
                Measure(name: "small (6\" to 6-7/8\" long)", grams: 101),
                Measure(name: "medium (7\" to 7-7/8\" long)", grams: 118),
                Measure(name: "large (8\" to 8-7/8\" long)", grams: 136),
            ]
        )

        let bare = ProposedLogEntry(item: item("banana"), food: banana, meal: .snacks)
        let large = ProposedLogEntry(item: item("banana", 1, "large"), food: banana, meal: .snacks)

        #expect(bare.portion == .measure(Measure(name: "medium (7\" to 7-7/8\" long)", grams: 118), count: 1))
        #expect(large.portion == .measure(Measure(name: "large (8\" to 8-7/8\" long)", grams: 136), count: 1))
    }

    @Test func itemsWithNoGoodMatchAreFlaggedNotGuessed() async throws {
        let proposal = try await propose([item("flat white"), item("broccoli")])

        #expect(proposal[0].food == nil)
        #expect(proposal[0].portion == nil)
        #expect(proposal[0].nutrition == nil)
        #expect(!proposal[0].isReady)
        #expect(proposal[1].food?.name == "Broccoli, raw")
    }

    @Test func packagedFoodsAreMatchedFromBrandedFoodsAfterGenericFoods() async throws {
        let textLog = try TextLog(
            parser: FakeParser(items: [item("larabar cashew cookie"), item("hummus", 30, "g")]),
            search: FoodSearch(logbook: logbook, genericFoods: generic, brandedFoods: BrandedFoodsFixture.build())
        )

        let proposal = try await textLog.proposal(for: "a larabar and some hummus", meal: .snacks)

        // Only Branded foods have the bar; Generic foods' plainer hummus still wins over Sabra's.
        #expect(proposal.map(\.food?.name) == ["Larabar Cashew Cookie Fruit & Nut Bar", "Hummus, commercial"])
        #expect(proposal.first?.portion == .measure(Measure(name: "serving, 1 bar", grams: 48), count: 1))
    }

    @Test func aUnitTheFoodHasNoMeasureForLeavesThePortionUnresolved() async throws {
        let proposal = try await propose([item("broccoli", 2, "slices"), item("hummus", 1)])

        #expect(proposal.map(\.food?.name) == ["Broccoli, raw", "Hummus, commercial"])
        #expect(proposal.map(\.portion) == [nil, nil])
        #expect(proposal.allSatisfy { !$0.isReady })
    }

    @Test func preparationNarrowsTheMatchOnlyWhenSomethingMatchesIt() async throws {
        let proposal = try await propose([
            item("bananas", 100, "g", preparation: "ripe"),
            item("broccoli", 100, "g", preparation: "steamed"),
        ])

        #expect(proposal.map(\.food?.name) == ["Bananas, raw, ripe", "Broccoli, raw"])
    }

    @Test func aFoodFromHistoryWinsATie() async throws {
        let mine = Food(
            reference: FoodReference(source: .branded, identifier: "00012345678905"),
            name: "Banana, raw",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 90, protein: 1, carbs: 23, fat: 0.3))
        )
        try logbook.log(mine, portion: .grams(100), to: .snacks, on: logbook.today)

        // "Banana, raw" from history and "Bananas, raw" from Generic foods match equally well.
        let proposal = try await propose([item("bananas", 120, "g")])

        #expect(proposal.first?.food == mine)
    }

    @Test func aFoodThatCanCountTheItemWinsAmongEquallyCloseNames() async throws {
        let mixture = Food(
            reference: FoodReference(source: .generic, identifier: "169904"),
            name: "Eggs, scrambled, frozen mixture",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 131, protein: 13.1, carbs: 7.5, fat: 5.6))
        )
        let large = Measure(name: "large", grams: 61)
        let scrambled = Food(
            reference: FoodReference(source: .generic, identifier: "172187"),
            name: "Egg, whole, cooked, scrambled",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 149, protein: 10, carbs: 1.6, fat: 11)),
            measures: [large]
        )
        try logbook.log(mixture, portion: .grams(100), to: .breakfast, on: logbook.today)
        try logbook.log(scrambled, portion: .measure(large, count: 1), to: .breakfast, on: logbook.today)

        // As the model writes it: repeated words and a unit of "count".
        let proposal = try await propose([item("scrambled eggs", 2, "count", preparation: "scrambled")])

        #expect(proposal.first?.food?.name == "Egg, whole, cooked, scrambled")
        #expect(proposal.first?.portion == .measure(large, count: 2))
    }

    @Test func aCloserNameIsNotTradedForAFoodThatCanCountTheItem() async throws {
        let raw = Food(
            reference: FoodReference(source: .generic, identifier: "2346411"),
            name: "Blueberries, raw",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 64, protein: 0.7, carbs: 14.6, fat: 0.3))
        )
        let cup = Measure(name: "cup", grams: 152)
        let dried = Food(
            reference: FoodReference(source: .generic, identifier: "171711"),
            name: "Blueberries, dried, sweetened",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 317, protein: 2.5, carbs: 80, fat: 2.5)),
            measures: [cup]
        )
        try logbook.log(raw, portion: .grams(100), to: .snacks, on: logbook.today)
        try logbook.log(dried, portion: .measure(cup, count: 1), to: .snacks, on: logbook.today)

        let proposal = try await propose([item("blueberries", 0.5, "cup")])

        #expect(proposal.first?.food?.name == "Blueberries, raw")
        #expect(proposal.first?.portion == nil)
    }

    @Test func eachItemCanNameItsOwnMeal() async throws {
        let proposal = try await propose([item("bananas", 1, meal: .breakfast), item("hummus", 30, "g")], meal: .dinner)

        #expect(proposal.map(\.meal) == [.breakfast, .dinner])
    }

    @Test func choosingAnotherFoodResolvesThePortionAgainstItsMeasures() async throws {
        var entry = try #require(try await propose([item("broccoli", 1.5, "cup")]).first)
        let chips = try #require(await generic.food(for: .generic(100002)))
        let hummus = try #require(await generic.food(for: .generic(2000002)))

        entry.choose(chips)
        #expect(entry.portion == .measure(Measure(name: "cup", grams: 75), count: 1.5))

        entry.choose(hummus)
        #expect(entry.food == hummus)
        #expect(entry.portion == nil)
    }

    @Test func aParserErrorReachesTheCaller() async throws {
        let textLog = TextLog(parser: FailingParser(), search: FoodSearch(logbook: logbook, genericFoods: generic))

        await #expect(throws: FailingParser.ModelError.self) {
            try await textLog.proposal(for: "two eggs", meal: .breakfast)
        }
    }
}

struct TextLogLoggingTests {
    @Test func confirmedEntriesAreLoggedIntoTheirMealsWithTheFoodsNutrition() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T08:00:00-05:00")
        let generic = try GenericFoodsFixture.build()
        let textLog = TextLog(
            parser: FakeParser(items: [item("bananas", 1), item("hummus", 2, "tbsp", meal: .snacks)]),
            search: FoodSearch(logbook: logbook, genericFoods: generic)
        )
        let proposal = try await textLog.proposal(for: "a banana and some hummus later", meal: .breakfast)

        let entries = try logbook.log(proposal, on: logbook.today)

        let summary = try logbook.summary(for: logbook.today)
        #expect(summary.entries(in: .breakfast).map(\.name) == ["Bananas, raw"])
        #expect(summary.entries(in: .snacks).map(\.name) == ["Hummus, commercial"])
        #expect(entries.map(\.nutrition) == proposal.compactMap(\.nutrition))
    }

    @Test func nothingIsLoggedWhileAnEntryIsUnmatchedOrHasNoPortion() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T08:00:00-05:00")
        let textLog = TextLog(
            parser: FakeParser(items: [item("bananas", 1), item("flat white")]),
            search: FoodSearch(logbook: logbook, genericFoods: try GenericFoodsFixture.build())
        )
        let proposal = try await textLog.proposal(for: "a banana and a flat white", meal: .breakfast)

        #expect(throws: TextLogError.entryNotReady) {
            try logbook.log(proposal, on: logbook.today)
        }
        #expect(try logbook.summary(for: logbook.today).totals == .zero)
    }
}
