import Foundation
import MacroMajorKit
import Testing

struct PortionTests {
    private let tablespoon = Measure(name: "tablespoon", grams: 16.95)

    @Test func weightsConvertToGrams() {
        #expect(Portion.grams(150).grams == 150)
        #expect(Portion.ounces(1).grams.isClose(to: 28.349523125))
        #expect(Portion.ounces(2.5).grams.isClose(to: 70.8738078125))
    }

    @Test func measureCountsConvertToGrams() {
        #expect(Portion.measure(tablespoon, count: 2).grams.isClose(to: 33.9))
        #expect(Portion.measure(tablespoon, count: 0.5).grams.isClose(to: 8.475))
        #expect(Portion.measure(tablespoon, count: 1.25).grams.isClose(to: 21.1875))
    }

    @Test func aPortionIsAnAmountOfAUnit() {
        #expect(Portion.ounces(3).unit == .ounces)
        #expect(Portion.ounces(3).amount == 3)
        #expect(Portion.measure(tablespoon, count: 1.5).unit == .measure(tablespoon))
        #expect(Portion.measure(tablespoon, count: 1.5).amount == 1.5)
        #expect(PortionUnit.grams.portion(80) == .grams(80))
        #expect(PortionUnit.measure(tablespoon).portion(0.75) == .measure(tablespoon, count: 0.75))
    }

    @Test func foodsOfferWeightsThenTheirMeasures() async throws {
        let generic = try GenericFoodsFixture.build()
        let broccoli = try #require(await generic.food(for: .generic(2000005)))
        let chips = try #require(await generic.food(for: .generic(100002)))

        #expect(broccoli.portionUnits == [.grams, .ounces, .measure(Measure(name: "cup, chopped", grams: 76))])
        // USDA's "oz" Measure is the same as logging in ounces, so it isn't offered twice.
        #expect(chips.portionUnits == [.grams, .ounces, .measure(Measure(name: "cup", grams: 75))])
    }
}

struct PortionLoggingTests {
    @Test func loggingOuncesComputesNutritionFromTheWeight() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:30:00-05:00")
        let hummus = try #require(await GenericFoodsFixture.build().food(for: .generic(2000002)))

        let entry = try logbook.log(hummus, portion: .ounces(2), to: .lunch, on: logbook.today)

        // 2 oz = 56.69904625 g of hummus at 229 kcal, 7.35 g protein per 100 g.
        #expect(entry.nutrition.macros.calories.isClose(to: 129.84081591))
        #expect(entry.nutrition.macros.protein.isClose(to: 4.16737989938))
        #expect(entry.portion == .ounces(2))
    }

    @Test func loggingAFractionalCountOfAMeasure() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T18:30:00-05:00")
        let broccoli = try #require(await GenericFoodsFixture.build().food(for: .generic(2000005)))
        let cup = try #require(broccoli.measures.first)

        let entry = try logbook.log(broccoli, portion: .measure(cup, count: 1.5), to: .dinner, on: logbook.today)

        // 1.5 cups chopped = 114 g.
        #expect(entry.nutrition == broccoli.nutrition(for: .grams(114)))
        #expect(entry.portion == .measure(cup, count: 1.5))
    }

    @Test func historyWithoutTheGenericDatabaseKeepsTheMeasureItWasLoggedIn() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T18:30:00-05:00")
        let broccoli = try #require(await GenericFoodsFixture.build().food(for: .generic(2000005)))
        let cup = try #require(broccoli.measures.first)
        try logbook.log(broccoli, portion: .measure(cup, count: 1.5), to: .dinner, on: logbook.today)

        let fromHistory = try #require(try await FoodSearch(logbook: logbook, genericFoods: nil)
            .results(for: "broccoli").history.first)

        #expect(fromHistory.measures == [cup])
        let oneCup = Portion.measure(cup, count: 1)
        #expect(fromHistory.nutrition(for: oneCup).macros.calories.isClose(to: broccoli.nutrition(for: oneCup).macros.calories))
    }

    @Test(arguments: [Portion.ounces(1.5), .measure(Measure(name: "cup, chopped", grams: 76), count: 0.5)])
    func portionsSurviveReopeningTheDatabase(portion: Portion) async throws {
        let directory = URL.temporaryDirectory.appending(path: "MacroMajorKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "user.sqlite")
        let clock = TestClock("2026-12-01T18:30:00-05:00")
        let broccoli = try #require(await GenericFoodsFixture.build().food(for: .generic(2000005)))

        let entry = try Logbook.fixture(clock: clock, database: .open(at: url))
            .log(broccoli, portion: portion, to: .dinner, on: Day(clock.now, calendar: testCalendar))

        let reopened = try Logbook.fixture(clock: clock, database: .open(at: url))
        #expect(try reopened.summary(for: reopened.today).entries(in: .dinner) == [entry])
    }

    @Test(arguments: [
        Portion.ounces(0), .ounces(-1), .ounces(.nan),
        .measure(Measure(name: "cup", grams: 76), count: 0),
        .measure(Measure(name: "cup", grams: 76), count: .infinity),
        .measure(Measure(name: "cup", grams: 0), count: 1),
    ])
    func rejectsPortionsNobodyAte(portion: Portion) async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:30:00-05:00")
        let broccoli = try #require(await GenericFoodsFixture.build().food(for: .generic(2000005)))

        #expect(throws: LogbookError.invalidPortion) {
            try logbook.log(broccoli, portion: portion, to: .lunch, on: logbook.today)
        }
    }
}
