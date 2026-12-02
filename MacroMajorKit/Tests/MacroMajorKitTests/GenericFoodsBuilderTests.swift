import FoodDatabaseBuilder
import Foundation
import MacroMajorKit
import Testing

struct GenericFoodsBuilderTests {
    @Test func prefixSearchFindsBuiltFoodsAsTheUserTypes() async throws {
        let generic = try GenericFoodsFixture.build()
        let search = try FoodSearch(logbook: .fixture(now: "2026-12-01T12:00:00-05:00"), genericFoods: generic)

        let names = try await search.results(for: "banan").genericFoods.map(\.name)

        #expect(names == [
            "Bananas, raw",
            "Bananas, raw, ripe",
            "Banana chips, dried",
            "Pie, banana cream",
            "Babyfood, fruit, bananas with tapioca",
            "Bread, banana, prepared from recipe, made with margarine",
        ])
    }

    @Test func keepsPer100GramNutritionWithFoundationFallbacks() async throws {
        let generic = try GenericFoodsFixture.build()

        // Energy and carbs only under Foundation's newer ids; fiber and sugar too.
        let hummus = try #require(await generic.food(for: .generic(2000002)))
        #expect(hummus.name == "Hummus, commercial")
        #expect(hummus.nutritionPer100Grams == Nutrition(
            macros: Macros(calories: 229, protein: 7.35, carbs: 14.9, fat: 17.1),
            fiber: 5.4,
            sugar: 0.34,
            sodium: 426,
            saturatedFat: 2.3
        ))

        // No classic energy: Atwater specific factors over general ones.
        let banana = try #require(await generic.food(for: .generic(2000001)))
        #expect(banana.nutritionPer100Grams.macros.calories == 97.5)
        #expect(banana.nutritionPer100Grams.fiber == 1.7)
        #expect(banana.nutritionPer100Grams.saturatedFat == nil)
    }

    @Test func keepsOneFoodPerNamePreferringFoundationAndTheNewestRelease() async throws {
        let generic = try GenericFoodsFixture.build()
        let search = try FoodSearch(logbook: .fixture(now: "2026-12-01T12:00:00-05:00"), genericFoods: generic)

        let bananas = try await search.results(for: "bananas raw").genericFoods

        #expect(bananas.map(\.reference) == [.generic(2000001), .generic(100007)])
        #expect(try await generic.food(for: .generic(100001)) == nil)
        #expect(try await generic.food(for: .generic(2000006)) == nil)
    }

    @Test func dropsSamplesAndFoodsWithoutCaloriesOrMacros() async throws {
        let generic = try GenericFoodsFixture.build()

        #expect(try await generic.food(for: .generic(2000003)) == nil)
        #expect(try await generic.food(for: .generic(2000004)) == nil)
    }

    @Test func measuresAreOneUnitWithItsWeight() async throws {
        let generic = try GenericFoodsFixture.build()

        let hummus = try #require(await generic.food(for: .generic(2000002)))
        let broccoli = try #require(await generic.food(for: .generic(2000005)))
        let chips = try #require(await generic.food(for: .generic(100002)))

        #expect(hummus.measures == [Measure(name: "tablespoon", grams: 16.95)])
        #expect(broccoli.measures == [Measure(name: "cup, chopped", grams: 76)])
        #expect(chips.measures == [Measure(name: "oz", grams: 28.35), Measure(name: "cup", grams: 75)])
    }

    @Test func foundationFoodsWithoutMeasuresBorrowTheReplacedSRLegacyMeasures() async throws {
        let output = GenericFoodsFixture.temporaryURL()
        let report = try GenericFoodsFixture.builder().build(to: output)
        let generic = try GenericFoodsDatabase.open(at: output)

        // Foundation's raspberries have no Measures; SR Legacy's same-named food had two.
        let raspberries = try #require(await generic.food(for: .generic(2000007)))
        #expect(raspberries.measures == [Measure(name: "cup", grams: 148), Measure(name: "berries", grams: 1.36)])
        #expect(raspberries.nutritionPer100Grams.macros.calories == 64)
        #expect(try await generic.food(for: .generic(100008)) == nil)

        // Foundation's banana has its own Measure, so SR Legacy's "cup, sliced" stays behind.
        let banana = try #require(await generic.food(for: .generic(2000001)))
        #expect(banana.measures.map(\.name) == [#"1 medium (7" to 7-7/8" long)"#])

        // Raspberries, and SR Legacy's crème fraîche from FNDDS (below).
        #expect(report.foodsWithBorrowedMeasures == 2)
    }

    @Test func onDuplicateNamesFoundationWinsThenSRLegacyThenFNDDS() async throws {
        let generic = try GenericFoodsFixture.build()

        // Foundation's broccoli keeps its own Measure; FNDDS's same-named food is dropped.
        let broccoli = try #require(await generic.food(for: .generic(2000005)))
        #expect(broccoli.measures == [Measure(name: "cup, chopped", grams: 76)])
        #expect(try await generic.food(for: .generic(2700005)) == nil)

        // SR Legacy's crème fraîche wins over FNDDS's "Creme fraiche" and, having no portions,
        // takes its tablespoon.
        let cremeFraiche = try #require(await generic.food(for: .generic(100004)))
        #expect(cremeFraiche.nutritionPer100Grams.macros.calories == 393)
        #expect(cremeFraiche.measures == [Measure(name: "tablespoon", grams: 15)])
        #expect(try await generic.food(for: .generic(2700004)) == nil)
    }

    @Test func readsFNDDSFoodsAsEatenWithTheirPortions() async throws {
        let generic = try GenericFoodsFixture.build()
        let search = try FoodSearch(logbook: .fixture(now: "2026-12-01T12:00:00-05:00"), genericFoods: generic)

        let latte = try #require(await search.results(for: "latte").genericFoods.first)

        // FNDDS numbers its nutrients the old way (208 = energy) and keeps portions as text.
        #expect(latte.reference == .generic(2700001))
        #expect(latte.name == "Coffee, Latte")
        #expect(latte.nutritionPer100Grams == Nutrition(
            macros: Macros(calories: 54, protein: 3.51, carbs: 5.17, fat: 2.12),
            fiber: 0,
            sugar: 4.64,
            sodium: 42,
            saturatedFat: 1.21
        ))
        #expect(latte.measures == [
            Measure(name: "fl oz", grams: 30),
            Measure(name: "cup (8 fl oz)", grams: 240),
            Measure(name: "small", grams: 360),
        ])
    }

    @Test func fnddsPortionsAreOneUnitInSequenceOrder() async throws {
        let generic = try GenericFoodsFixture.build()

        let bagel = try #require(await generic.food(for: .generic(2700003)))
        let spinach = try #require(await generic.food(for: .generic(2700002)))

        // "1/2 bagel" weighs half a bagel; a raw ounce's cooked yield isn't a portion anyone eats.
        #expect(bagel.measures == [Measure(name: "bagel", grams: 105), Measure(name: "miniature", grams: 26)])
        #expect(spinach.measures == [Measure(name: "cup", grams: 25), Measure(name: "baby leaf", grams: 0.6)])
    }

    @Test func foundationFoodsTakeMeasuresFromTheirReviewedSourceFood() async throws {
        let output = GenericFoodsFixture.temporaryURL()
        let report = try GenericFoodsFixture.builder().build(to: output)
        let generic = try GenericFoodsDatabase.open(at: output)

        // Mapped to an SR Legacy food of another name, and to an FNDDS food.
        let apples = try #require(await generic.food(for: .generic(2000009)))
        #expect(apples.measures == [Measure(name: #"medium (3" dia)"#, grams: 182), Measure(name: "cup slices", grams: 109)])
        #expect(apples.nutritionPer100Grams.macros.calories == 64.7)
        let babySpinach = try #require(await generic.food(for: .generic(2000008)))
        #expect(babySpinach.measures == [Measure(name: "cup", grams: 25), Measure(name: "baby leaf", grams: 0.6)])
        // The source foods stay foods of their own.
        #expect(try await generic.food(for: .generic(100009)) != nil)

        // The reviewed source wins over the same-named FNDDS food, which has no tablespoon.
        let cream = try #require(await generic.food(for: .generic(2000011)))
        #expect(cream.measures == [Measure(name: "tbsp", grams: 15), Measure(name: "cup, whipped", grams: 120)])
        #expect(try await generic.food(for: .generic(2700006)) == nil)

        #expect(report.foodsWithMappedMeasures == 3)
        // Bananas and broccoli have Measures of their own.
        #expect(report.unusedMeasureSources == 2)
        // Fonio has no source and no Measures.
        #expect(report.foundationFoodsWithoutMeasures == 1)
    }

    @Test(arguments: [
        // Source food renamed in a later release.
        #"2000009,"Apples, fuji, with skin, raw",100009,"Apples, raw""#,
        // Foundation food renamed.
        #"2000009,"Apples, fuji, raw",100009,"Apples, raw, with skin""#,
        // No such source food.
        #"2000009,"Apples, fuji, with skin, raw",999999,"Apples, raw, with skin""#,
        // A source with nothing to give.
        #"2000009,"Apples, fuji, with skin, raw",100003,"Babyfood, fruit, bananas with tapioca""#,
    ])
    func refusesAMeasureSourceThatNoLongerMatchesTheReleases(row: String) throws {
        let sources = try GenericFoodsFixture.measureSources(row + "\n")

        #expect(throws: FoodDatabaseBuilderError.invalidMeasureSource(sources, line: 2)) {
            try GenericFoodsFixture.builder(measureSources: sources).build(to: GenericFoodsFixture.temporaryURL())
        }
    }

    @Test func findsFoodsByTheirReviewedAliasesAfterNameMatches() async throws {
        let search = try FoodSearch(logbook: .fixture(now: "2026-12-01T12:00:00-05:00"), genericFoods: GenericFoodsFixture.build())

        // USDA has no flat white; the alias file points it at the latte, which keeps its name.
        let flatWhite = try await search.results(for: "flat whi").genericFoods
        #expect(flatWhite.map(\.name) == ["Coffee, Latte"])
        #expect(try await search.results(for: "latte").genericFoods.map(\.name) == ["Coffee, Latte"])
    }

    @Test(arguments: [#"2700001,"Coffee, latte",flat white"#, #"2799999,"Coffee, Latte",flat white"#, #"2700005,"Broccoli, raw",greens"#])
    func refusesAnAliasForAFoodThatIsNotKept(row: String) throws {
        let aliases = try GenericFoodsFixture.aliases(row + "\n")

        #expect(throws: FoodDatabaseBuilderError.invalidAlias(aliases, line: 2)) {
            try GenericFoodsFixture.builder(aliases: aliases).build(to: GenericFoodsFixture.temporaryURL())
        }
    }

    @Test func refusesAReleaseMissingAFile() throws {
        let broken = FileManager.default.temporaryDirectory.appending(path: "usda-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: broken, withIntermediateDirectories: true)
        for file in ["food.csv", "measure_unit.csv"] {
            try FileManager.default.copyItem(
                at: GenericFoodsFixture.foundation.appending(path: file),
                to: broken.appending(path: file)
            )
        }

        #expect(throws: FoodDatabaseBuilderError.missingFile(broken.appending(path: "food_nutrient.csv"))) {
            try GenericFoodsFixture.builder(foundation: broken).build(to: GenericFoodsFixture.temporaryURL())
        }
    }
}

extension FoodReference {
    static func generic(_ fdcID: Int) -> FoodReference {
        FoodReference(source: .generic, identifier: String(fdcID))
    }
}
