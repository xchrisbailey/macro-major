import Foundation
import MacroMajorKit
import Testing

struct CustomFoodTests {
    let logbook: Logbook

    init() throws {
        logbook = try .fixture(now: "2026-12-01T12:00:00-05:00")
    }

    /// A protein bar typed from its label: values for one 60 g bar.
    private var proteinBar: CustomFood {
        CustomFood(
            name: "Protein bar",
            basis: .serving(Measure(name: "bar", grams: 60)),
            nutrition: Nutrition(
                macros: Macros(calories: 240, protein: 20, carbs: 24, fat: 9),
                fiber: 6,
                sugar: 3,
                sodium: 180,
                saturatedFat: 4.5
            )
        )
    }

    @Test func aPerServingCustomFoodLogsOneServingAtTheLabelValues() throws {
        let bar = try logbook.createCustomFood(proteinBar)

        let entry = try logbook.log(bar.food, portion: .measure(Measure(name: "bar", grams: 60), count: 1), to: .snacks, on: logbook.today)

        #expect(entry.nutrition.macros.calories.isClose(to: 240))
        #expect(entry.nutrition.macros.protein.isClose(to: 20))
        #expect(entry.nutrition.sodium?.isClose(to: 180) == true)
        #expect(entry.food == FoodReference(source: .custom, identifier: bar.id.uuidString.lowercased()))
        #expect(entry.name == "Protein bar")
    }

    @Test func aPer100GramCustomFoodOffersWeightsThenItsMeasures() throws {
        let slice = Measure(name: "slice", grams: 38)
        let bread = try logbook.createCustomFood(CustomFood(
            name: "Bakery sourdough",
            basis: .per100Grams,
            nutrition: Nutrition(macros: Macros(calories: 250, protein: 9, carbs: 48, fat: 1.5)),
            measures: [slice]
        ))

        #expect(bread.food.portionUnits == [.grams, .ounces, .measure(slice)])
        let twoSlices = try logbook.log(bread.food, portion: .measure(slice, count: 2), to: .breakfast, on: logbook.today)
        #expect(twoSlices.nutrition.macros.calories.isClose(to: 190))
        #expect(twoSlices.nutrition.fiber == nil)
    }

    @Test func aCustomFoodReadsBackAsEnteredAfterReopening() throws {
        let directory = URL.temporaryDirectory.appending(path: "MacroMajorKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "user.sqlite")
        let clock = TestClock("2026-12-01T12:00:00-05:00")
        var bar = proteinBar
        bar.measures = [Measure(name: "half bar", grams: 30), Measure(name: "bite", grams: 10)]
        bar.barcode = "0012345678905"

        let created = try Logbook.fixture(clock: clock, database: .open(at: url)).createCustomFood(bar)

        let reopened = try Logbook.fixture(clock: clock, database: .open(at: url))
        #expect(try reopened.customFood(id: created.id) == bar)
        #expect(try reopened.customFood(for: created.reference) == bar)
    }

    @Test func editingACustomFoodLeavesItsLogEntriesUnchanged() throws {
        let bar = try logbook.createCustomFood(proteinBar)
        let serving = Portion.measure(Measure(name: "bar", grams: 60), count: 1)
        let before = try logbook.log(bar.food, portion: serving, to: .snacks, on: logbook.today)

        var edited = bar
        edited.name = "Protein bar (new recipe)"
        edited.nutrition.macros = Macros(calories: 200, protein: 22, carbs: 18, fat: 6)
        edited.nutrition.sodium = nil
        try logbook.updateCustomFood(edited)

        let entries = try logbook.summary(for: logbook.today).entries(in: .snacks)
        #expect(entries == [before])
        #expect(entries.first?.nutrition.macros.calories == 240)
        #expect(entries.first?.name == "Protein bar")
        #expect(try logbook.customFood(id: bar.id) == edited)
        let after = try logbook.log(edited.food, portion: serving, to: .snacks, on: logbook.today)
        #expect(after.nutrition.macros.calories.isClose(to: 200))
    }

    @Test func deletingACustomFoodKeepsItsLogEntriesShowing() throws {
        let bar = try logbook.createCustomFood(proteinBar)
        let entry = try logbook.log(bar.food, portion: .grams(30), to: .snacks, on: logbook.today)

        try logbook.deleteCustomFood(id: bar.id)

        #expect(try logbook.customFood(id: bar.id) == nil)
        let summary = try logbook.summary(for: logbook.today)
        #expect(summary.entries(in: .snacks) == [entry])
        #expect(summary.entries(in: .snacks).first?.name == "Protein bar")
        #expect(summary.entries(in: .snacks).first?.nutrition.macros.calories.isClose(to: 120) == true)
        #expect(throws: CustomFoodError.notFound) { try logbook.updateCustomFood(bar) }
        #expect(throws: CustomFoodError.notFound) { try logbook.deleteCustomFood(id: bar.id) }
    }

    @Test func namesAndMeasureNamesAreTrimmed() throws {
        var bar = proteinBar
        bar.name = "  Protein bar \n"
        bar.basis = .serving(Measure(name: " bar ", grams: 60))

        let saved = try logbook.createCustomFood(bar)

        #expect(saved.name == "Protein bar")
        #expect(saved.basis == .serving(Measure(name: "bar", grams: 60)))
        #expect(try logbook.customFood(id: saved.id)?.name == "Protein bar")
    }

    @Test(arguments: [
        (CustomFood(name: " ", basis: .per100Grams, nutrition: Nutrition(macros: .zero)), CustomFoodError.blankName),
        (CustomFood(name: "Bar", basis: .per100Grams, nutrition: Nutrition(macros: Macros(calories: -1, protein: 0, carbs: 0, fat: 0))), .invalidNutrition),
        (CustomFood(name: "Bar", basis: .per100Grams, nutrition: Nutrition(macros: .zero, sodium: .nan)), .invalidNutrition),
        (CustomFood(name: "Bar", basis: .serving(Measure(name: "bar", grams: 0)), nutrition: Nutrition(macros: .zero)), .invalidMeasure),
        (CustomFood(name: "Bar", basis: .per100Grams, nutrition: Nutrition(macros: .zero), measures: [Measure(name: "", grams: 10)]), .invalidMeasure),
    ])
    func rejectsCustomFoodsThatCantBeLogged(food: CustomFood, error: CustomFoodError) throws {
        #expect(throws: error) { try logbook.createCustomFood(food) }
    }

    @Test func customFoodsAreFoundInTheHistoryGroupBeforeTheyAreLogged() async throws {
        let bar = try logbook.createCustomFood(proteinBar)
        let generic = try GenericFoodsFixture.build()

        let results = try await FoodSearch(logbook: logbook, genericFoods: generic).results(for: "prot")

        #expect(results.history == [bar.food])
        #expect(results.genericFoods.isEmpty)
    }

    @Test func customFoodsRankWithHistoryByMatchThenUse() async throws {
        let banana = try #require(await GenericFoodsFixture.build().food(for: .generic(100002)))
        try logbook.log(banana, portion: .grams(30), to: .snacks, on: logbook.today)
        try logbook.createCustomFood(CustomFood(name: "Banana bread", basis: .per100Grams, nutrition: Nutrition(macros: Macros(calories: 320, protein: 5, carbs: 50, fat: 11))))
        let smoothie = try logbook.createCustomFood(CustomFood(name: "Banana smoothie", basis: .per100Grams, nutrition: Nutrition(macros: Macros(calories: 90, protein: 3, carbs: 18, fat: 1))))
        try logbook.log(smoothie.food, portion: .grams(300), to: .breakfast, on: logbook.today)
        try logbook.log(smoothie.food, portion: .grams(300), to: .breakfast, on: logbook.today)

        let history = try await FoodSearch(logbook: logbook, genericFoods: nil).results(for: "banana").history

        // Prefix tier: smoothie (used twice), chips (once), bread (never).
        #expect(history.map(\.name) == ["Banana smoothie", "Banana chips, dried", "Banana bread"])
        #expect(history.first == smoothie.food)
    }

    @Test func searchFindsACustomFoodByItsCurrentName() async throws {
        let bar = try logbook.createCustomFood(proteinBar)
        try logbook.log(bar.food, portion: .grams(60), to: .snacks, on: logbook.today)
        var renamed = bar
        renamed.name = "Oat bar"
        renamed.nutrition.macros.calories = 210
        try logbook.updateCustomFood(renamed)
        let search = FoodSearch(logbook: logbook, genericFoods: nil)

        #expect(try await search.results(for: "oat").history == [renamed.food])
        #expect(try await search.results(for: "protein").history.isEmpty)
    }

    @Test func deletedCustomFoodsLeaveSearchEvenIfLogged() async throws {
        let bar = try logbook.createCustomFood(proteinBar)
        try logbook.log(bar.food, portion: .grams(60), to: .snacks, on: logbook.today)

        try logbook.deleteCustomFood(id: bar.id)

        #expect(try await FoodSearch(logbook: logbook, genericFoods: nil).results(for: "protein").isEmpty)
    }

    @Test func loggingACustomFoodAgainUsesItsCurrentValuesUntilItIsDeleted() async throws {
        let bar = try logbook.createCustomFood(proteinBar)
        let serving = Portion.measure(Measure(name: "bar", grams: 60), count: 1)
        let past = try logbook.log(bar.food, portion: serving, to: .snacks, on: logbook.today)
        var edited = bar
        edited.nutrition.macros.calories = 200
        try logbook.updateCustomFood(edited)
        let search = FoodSearch(logbook: logbook, genericFoods: nil)

        let again = try await logbook.logAgain(past, as: search.currentFood(for: past), to: .lunch, on: logbook.today)
        #expect(again.nutrition.macros.calories.isClose(to: 200))

        try logbook.deleteCustomFood(id: bar.id)
        #expect(try await search.currentFood(for: past) == nil)
        let afterDelete = try await logbook.logAgain(past, as: search.currentFood(for: past), to: .dinner, on: logbook.today)
        #expect(afterDelete.nutrition == past.nutrition)
    }

    @Test func aCustomFoodWithNoCaloriesIsAllowed() throws {
        let water = try logbook.createCustomFood(CustomFood(name: "Sparkling water", basis: .per100Grams, nutrition: Nutrition(macros: .zero)))

        #expect(try logbook.customFood(id: water.id)?.nutrition.macros == .zero)
    }
}
