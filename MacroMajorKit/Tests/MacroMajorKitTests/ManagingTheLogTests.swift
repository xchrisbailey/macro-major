import Foundation
import MacroMajorKit
import Testing

/// Editing, moving, deleting, copying and logging again, across Days.
struct ManagingTheLogTests {
    let clock = TestClock("2026-12-01T12:30:00-05:00")
    let logbook: Logbook
    let hummus: Food

    init() async throws {
        logbook = try Logbook.fixture(clock: clock)
        hummus = try #require(await GenericFoodsFixture.build().food(for: .generic(2000002)))
    }

    var today: Day { logbook.today }
    var yesterday: Day { today.adding(days: -1, calendar: testCalendar) }

    // MARK: - Logging into any Day

    @Test func logsIntoAPastDayWithoutTouchingToday() throws {
        let entry = try logbook.log(hummus, portion: .grams(100), to: .lunch, on: yesterday)

        #expect(try logbook.summary(for: yesterday).entries(in: .lunch) == [entry])
        #expect(try logbook.summary(for: today).totals == .zero)
    }

    // MARK: - Editing

    @Test func editingThePortionRecomputesItsNutrition() throws {
        let logged = try logbook.log(hummus, portion: .grams(150), to: .lunch, on: today)

        let edited = try logbook.updateLogEntry(logged.id, portion: .grams(50))

        #expect(edited.portion == .grams(50))
        #expect(edited.nutrition.macros.calories.isClose(to: 114.5))
        #expect(edited.nutrition.macros.protein.isClose(to: 3.675))
        #expect(edited.nutrition.sodium?.isClose(to: 213) == true)
        #expect(edited.food == logged.food)
        #expect(edited.meal == .lunch)
        #expect(try logbook.summary(for: today).entries(in: .lunch) == [edited])
        #expect(try logbook.summary(for: today).totals.calories.isClose(to: 114.5))
    }

    @Test func editingCanSwitchAMeasurePortionToOunces() throws {
        let tablespoon = Measure(name: "tablespoon", grams: 15)
        let logged = try logbook.log(hummus, portion: .measure(tablespoon, count: 2), to: .lunch, on: today)

        let edited = try logbook.updateLogEntry(logged.id, portion: .ounces(2))

        #expect(edited.portion == .ounces(2))
        // 229 kcal per 100 g × 2 oz (56.7 g).
        #expect(edited.nutrition.macros.calories.isClose(to: 2.29 * 2 * Portion.gramsPerOunce))
    }

    @Test func changingTheMealMovesTheEntry() throws {
        let logged = try logbook.log(hummus, portion: .grams(150), to: .lunch, on: today)

        let moved = try logbook.updateLogEntry(logged.id, meal: .snacks)

        let summary = try logbook.summary(for: today)
        #expect(summary.entries(in: .lunch).isEmpty)
        #expect(summary.entries(in: .snacks) == [moved])
        #expect(moved.nutrition == logged.nutrition)
        #expect(moved.portion == logged.portion)
    }

    @Test func changingTheDayMovesTheEntryToThatDay() throws {
        let logged = try logbook.quickAdd(Macros(calories: 300, protein: 20, carbs: 30, fat: 10), to: .dinner, on: today)

        let moved = try logbook.updateLogEntry(logged.id, meal: .lunch, day: yesterday)

        #expect(try logbook.summary(for: today).totals == .zero)
        #expect(try logbook.summary(for: yesterday).entries(in: .lunch) == [moved])
    }

    @Test(arguments: [0, -5, Double.nan, .infinity])
    func editingRejectsPortionsNobodyAte(grams: Double) throws {
        let logged = try logbook.log(hummus, portion: .grams(150), to: .lunch, on: today)

        #expect(throws: LogbookError.invalidPortion) {
            try logbook.updateLogEntry(logged.id, portion: .grams(grams))
        }
        #expect(try logbook.summary(for: today).entries(in: .lunch) == [logged])
    }

    @Test func aQuickAddHasNoPortionToEdit() throws {
        let logged = try logbook.quickAdd(Macros(calories: 300, protein: 20, carbs: 30, fat: 10), to: .dinner, on: today)

        #expect(throws: LogbookError.quickAddHasNoPortion) {
            try logbook.updateLogEntry(logged.id, portion: .grams(100))
        }
    }

    @Test func editingAMissingEntryThrows() throws {
        #expect(throws: LogbookError.logEntryNotFound) {
            try logbook.updateLogEntry(UUID(), meal: .lunch)
        }
    }

    // MARK: - Deleting

    @Test func deletingAnEntryRemovesItAndUpdatesTheTotals() throws {
        let kept = try logbook.log(hummus, portion: .grams(100), to: .lunch, on: today)
        let deleted = try logbook.quickAdd(Macros(calories: 500, protein: 10, carbs: 60, fat: 20), to: .lunch, on: today)

        try logbook.deleteLogEntry(id: deleted.id)
        // Deleting again does nothing.
        try logbook.deleteLogEntry(id: deleted.id)

        let summary = try logbook.summary(for: today)
        #expect(summary.entries(in: .lunch) == [kept])
        #expect(summary.totals == kept.nutrition.macros)
    }

    // MARK: - Copying

    @Test func copyingAMealDuplicatesItsEntriesOntoTheTargetDay() throws {
        let hummusEntry = try logbook.log(hummus, portion: .grams(150), to: .breakfast, on: yesterday)
        let coffee = try logbook.quickAdd(Macros(calories: 60, protein: 3, carbs: 5, fat: 3), name: "Flat white", to: .breakfast, on: yesterday)
        _ = try logbook.quickAdd(Macros(calories: 700, protein: 40, carbs: 70, fat: 25), to: .dinner, on: yesterday)

        let copies = try logbook.copyMeal(.breakfast, from: yesterday, to: today)

        let copied = try logbook.summary(for: today).entries(in: .breakfast)
        #expect(copied == copies)
        #expect(copied.map(\.name) == ["Hummus, commercial", "Flat white"])
        #expect(copied.map(\.food) == [hummusEntry.food, nil])
        #expect(copied.map(\.portion) == [hummusEntry.portion, nil])
        #expect(copied.map(\.nutrition) == [hummusEntry.nutrition, coffee.nutrition])
        #expect(Set(copied.map(\.id)).isDisjoint(with: [hummusEntry.id, coffee.id]))
        #expect(try logbook.summary(for: today).entries(in: .dinner).isEmpty)
        // The source Meal is untouched.
        #expect(try logbook.summary(for: yesterday).entries(in: .breakfast) == [hummusEntry, coffee])
    }

    @Test func copyingAMealCanLandInAnotherMeal() throws {
        let lunch = try logbook.log(hummus, portion: .grams(150), to: .lunch, on: yesterday)

        let copies = try logbook.copyMeal(.lunch, from: yesterday, to: today, meal: .dinner)

        #expect(try logbook.summary(for: today).entries(in: .dinner) == copies)
        #expect(copies.map(\.nutrition) == [lunch.nutrition])
        #expect(try logbook.summary(for: today).entries(in: .lunch).isEmpty)
    }

    @Test func copyingADayDuplicatesEveryMealIntoTheSameMeals() throws {
        let breakfast = try logbook.log(hummus, portion: .grams(50), to: .breakfast, on: yesterday)
        let dinner = try logbook.quickAdd(Macros(calories: 700, protein: 40, carbs: 70, fat: 25), to: .dinner, on: yesterday)
        let alreadyToday = try logbook.quickAdd(Macros(calories: 100, protein: 1, carbs: 20, fat: 1), to: .breakfast, on: today)

        let copies = try logbook.copyDay(yesterday, to: today)

        let summary = try logbook.summary(for: today)
        #expect(copies.count == 2)
        #expect(summary.entries(in: .breakfast).map(\.nutrition) == [alreadyToday.nutrition, breakfast.nutrition])
        #expect(summary.entries(in: .dinner).map(\.nutrition) == [dinner.nutrition])
        #expect(summary.totals == alreadyToday.nutrition.macros + breakfast.nutrition.macros + dinner.nutrition.macros)
    }

    @Test func copyingAnEmptyMealCopiesNothing() throws {
        #expect(try logbook.copyMeal(.snacks, from: yesterday, to: today).isEmpty)
        #expect(try logbook.copyDay(yesterday, to: today).isEmpty)
    }

    // MARK: - Logging again

    @Test func loggingAgainCreatesANewEntryWithTheSameFoodAndPortion() async throws {
        let past = try logbook.log(hummus, portion: .grams(150), to: .lunch, on: yesterday)
        let search = try FoodSearch(logbook: logbook, genericFoods: GenericFoodsFixture.build())
        clock.set("2026-12-01T13:00:00-05:00")

        let again = try await logbook.logAgain(past, as: search.currentFood(for: past), to: .lunch, on: today)

        #expect(again.id != past.id)
        #expect(again.food == past.food)
        #expect(again.portion == past.portion)
        #expect(again.name == past.name)
        #expect(again.nutrition.macros.calories.isClose(to: past.nutrition.macros.calories))
        #expect(again.loggedAt == date("2026-12-01T13:00:00-05:00"))
        #expect(try logbook.summary(for: today).entries(in: .lunch) == [again])
        #expect(try logbook.summary(for: yesterday).entries(in: .lunch) == [past])
    }

    @Test func loggingAgainUsesTheFoodAsItIsNow() async throws {
        let banana = try #require(await GenericFoodsFixture.build().food(for: .generic(2000001)))
        let past = try logbook.log(banana, portion: .grams(120), to: .breakfast, on: yesterday)
        let revised = try GenericFoodsFixture.build(foundation: GenericFoodsFixture.foundationWithRevisedBanana())
        let search = FoodSearch(logbook: logbook, genericFoods: revised)

        let again = try await logbook.logAgain(past, as: search.currentFood(for: past), to: .breakfast, on: today)

        #expect(again.nutrition.macros.calories.isClose(to: 144))
        #expect(again.portion == .grams(120))
        // The past entry keeps what it had (ADR 0003).
        #expect(try logbook.summary(for: yesterday).entries(in: .breakfast).first?.nutrition.macros.calories.isClose(to: 117) == true)
    }

    @Test func loggingAgainKeepsTheEntrysNutritionWhenTheFoodIsGone() async throws {
        let past = try logbook.log(hummus, portion: .grams(150), to: .lunch, on: yesterday)
        // No Generic foods database: the Food can't be resolved.
        let search = FoodSearch(logbook: logbook, genericFoods: nil)

        let food = try await search.currentFood(for: past)
        let again = try logbook.logAgain(past, as: food, to: .dinner, on: today)

        #expect(again.nutrition == past.nutrition)
        #expect(again.food == past.food)
        #expect(again.portion == past.portion)
        #expect(try logbook.summary(for: today).entries(in: .dinner) == [again])
    }

    @Test func loggingAQuickAddAgainCopiesItsNumbers() throws {
        let past = try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), name: "Burrito bowl", to: .lunch, on: yesterday)

        let again = try logbook.logAgain(past, to: .lunch, on: today)

        #expect(again.isQuickAdd)
        #expect(again.name == "Burrito bowl")
        #expect(again.nutrition == past.nutrition)
        #expect(again.id != past.id)
    }

    @Test func loggingAgainIgnoresADifferentFood() async throws {
        let past = try logbook.log(hummus, portion: .grams(150), to: .lunch, on: yesterday)
        let banana = try #require(await GenericFoodsFixture.build().food(for: .generic(2000001)))

        let again = try logbook.logAgain(past, as: banana, to: .lunch, on: today)

        #expect(again.food == past.food)
        #expect(again.nutrition == past.nutrition)
    }
}
