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
        let report = try GenericFoodsBuilder(foundation: GenericFoodsFixture.foundation, srLegacy: GenericFoodsFixture.srLegacy)
            .build(to: output)
        let generic = try GenericFoodsDatabase.open(at: output)

        // Foundation's raspberries have no Measures; SR Legacy's same-named food had two.
        let raspberries = try #require(await generic.food(for: .generic(2000007)))
        #expect(raspberries.measures == [Measure(name: "cup", grams: 148), Measure(name: "berries", grams: 1.36)])
        #expect(raspberries.nutritionPer100Grams.macros.calories == 64)
        #expect(try await generic.food(for: .generic(100008)) == nil)

        // Foundation's banana has its own Measure, so SR Legacy's "cup, sliced" stays behind.
        let banana = try #require(await generic.food(for: .generic(2000001)))
        #expect(banana.measures.map(\.name) == [#"1 medium (7" to 7-7/8" long)"#])

        #expect(report.foodsWithBorrowedMeasures == 1)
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
            try GenericFoodsBuilder(foundation: broken, srLegacy: GenericFoodsFixture.srLegacy)
                .build(to: GenericFoodsFixture.temporaryURL())
        }
    }
}

extension FoodReference {
    static func generic(_ fdcID: Int) -> FoodReference {
        FoodReference(source: .generic, identifier: String(fdcID))
    }
}
