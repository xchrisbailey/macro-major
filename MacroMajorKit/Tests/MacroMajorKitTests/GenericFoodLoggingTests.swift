import Foundation
import MacroMajorKit
import Testing

struct GenericFoodLoggingTests {
    @Test func loggingGramsComputesNutritionFromPer100GramValues() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:30:00-05:00")
        let hummus = try #require(await GenericFoodsFixture.build().food(for: .generic(2000002)))

        let entry = try logbook.log(hummus, portion: .grams(150), to: .lunch, on: logbook.today)

        #expect(entry.food == .generic(2000002))
        #expect(entry.name == "Hummus, commercial")
        #expect(entry.portion == .grams(150))
        // 1.5 × the per-100 g values.
        let nutrition = entry.nutrition
        #expect(nutrition.macros.calories.isClose(to: 343.5))
        #expect(nutrition.macros.protein.isClose(to: 11.025))
        #expect(nutrition.macros.carbs.isClose(to: 22.35))
        #expect(nutrition.macros.fat.isClose(to: 25.65))
        #expect(nutrition.fiber?.isClose(to: 8.1) == true)
        #expect(nutrition.sugar?.isClose(to: 0.51) == true)
        #expect(nutrition.sodium?.isClose(to: 639) == true)
        #expect(nutrition.saturatedFat?.isClose(to: 3.45) == true)
        #expect(try logbook.summary(for: logbook.today).entries(in: .lunch) == [entry])
    }

    @Test func unknownExtraNutrientsStayUnknown() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:30:00-05:00")
        let broccoli = try #require(await GenericFoodsFixture.build().food(for: .generic(2000005)))

        let entry = try logbook.log(broccoli, portion: .grams(50), to: .dinner, on: logbook.today)

        #expect(entry.nutrition.fiber?.isClose(to: 1.2) == true)
        #expect(entry.nutrition.sugar == nil)
        #expect(entry.nutrition.sodium == nil)
    }

    @Test(arguments: [0, -20, Double.nan, .infinity])
    func rejectsWeightsNobodyAte(grams: Double) async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:30:00-05:00")
        let hummus = try #require(await GenericFoodsFixture.build().food(for: .generic(2000002)))

        #expect(throws: LogbookError.invalidPortion) {
            try logbook.log(hummus, portion: .grams(grams), to: .lunch, on: logbook.today)
        }
        #expect(try logbook.summary(for: logbook.today).entries(in: .lunch).isEmpty)
    }

    @Test func entriesKeepTheirNutritionWhenUSDADataChanges() async throws {
        let database = try UserDatabase.inMemory()
        let clock = TestClock("2026-12-01T08:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock, database: database)
        let banana = try #require(await GenericFoodsFixture.build().food(for: .generic(2000001)))
        let logged = try logbook.log(banana, portion: .grams(120), to: .breakfast, on: logbook.today)

        // A later USDA release revises the banana's calories from 97.5 to 120 per 100 g.
        let revised = try GenericFoodsFixture.build(foundation: GenericFoodsFixture.foundationWithRevisedBanana())
        let search = FoodSearch(logbook: logbook, genericFoods: revised)

        let entry = try #require(try logbook.summary(for: logbook.today).entries(in: .breakfast).first)
        #expect(entry.nutrition == logged.nutrition)
        #expect(entry.nutrition.macros.calories.isClose(to: 117))
        #expect(entry.portion == .grams(120))
        // Logging it again from history uses the new release.
        let fromHistory = try #require(try await search.results(for: "banana").history.first)
        #expect(fromHistory.nutritionPer100Grams.macros.calories == 120)
    }
}

extension Double {
    func isClose(to other: Double) -> Bool {
        abs(self - other) < 0.000_001
    }
}
