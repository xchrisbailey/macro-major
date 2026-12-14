import Foundation
import MacroMajorKit
import Testing

struct QuickAddTests {
    @Test func quickAddLandsInTheChosenMealWithNoFood() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T19:30:00-05:00")

        let entry = try logbook.quickAdd(
            Macros(calories: 650, protein: 40, carbs: 55, fat: 28),
            to: .dinner,
            on: logbook.today
        )

        let summary = try logbook.summary(for: logbook.today)
        #expect(summary.entries(in: .dinner) == [entry])
        #expect(entry.food == nil)
        #expect(entry.nutrition.macros == Macros(calories: 650, protein: 40, carbs: 55, fat: 28))
        #expect(summary.entries(in: .breakfast).isEmpty)
        #expect(summary.entries(in: .lunch).isEmpty)
        #expect(summary.entries(in: .snacks).isEmpty)
    }
}

extension QuickAddTests {
    @Test(arguments: [
        Macros(calories: -100, protein: 10, carbs: 10, fat: 5),
        Macros(calories: 300, protein: -1, carbs: 10, fat: 5),
        Macros(calories: .nan, protein: 10, carbs: 10, fat: 5),
        Macros(calories: 300, protein: 10, carbs: .infinity, fat: 5),
        Macros.zero,
    ])
    func quickAddRejectsNegativeUnreadableOrEmptyNumbers(macros: Macros) throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")

        #expect(throws: LogbookError.invalidQuickAdd) {
            try logbook.quickAdd(macros, to: .lunch, on: logbook.today)
        }
        #expect(try logbook.summary(for: logbook.today).entries(in: .lunch).isEmpty)
    }

    @Test func quickAddKeepsAnOptionalNameTrimmed() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let macros = Macros(calories: 800, protein: 35, carbs: 90, fat: 30)

        let named = try logbook.quickAdd(macros, name: "  Burrito bowl ", to: .lunch, on: logbook.today)
        let blank = try logbook.quickAdd(macros, name: "   ", to: .lunch, on: logbook.today)

        #expect(named.name == "Burrito bowl")
        #expect(blank.name == nil)
    }
}

extension QuickAddTests {
    @Test func aQuickAddsCaloriesAndMacrosCanBeChangedAfterLogging() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let entry = try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), name: "Burrito", to: .lunch, on: logbook.today)

        try logbook.updateLogEntry(entry.id, macros: Macros(calories: 720, protein: 42, carbs: 60, fat: 31), meal: .dinner)

        let updated = try #require(logbook.summary(for: logbook.today).entries(in: .dinner).first)
        #expect(updated.nutrition == Nutrition(macros: Macros(calories: 720, protein: 42, carbs: 60, fat: 31)))
        #expect(updated.name == "Burrito")
        #expect(updated.food == nil)
    }

    @Test func onlyAQuickAddTakesTypedMacrosAndTheyMustBeValid() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let quickAdd = try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), to: .lunch, on: logbook.today)
        let food = Food(
            reference: FoodReference(source: .custom, identifier: UUID().uuidString.lowercased()),
            name: "Toast",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 260, protein: 9, carbs: 49, fat: 3))
        )
        let logged = try logbook.log(food, portion: .grams(50), to: .breakfast, on: logbook.today)

        #expect(throws: LogbookError.invalidQuickAdd) {
            try logbook.updateLogEntry(quickAdd.id, macros: .zero)
        }
        #expect(throws: LogbookError.invalidQuickAdd) {
            try logbook.updateLogEntry(quickAdd.id, macros: Macros(calories: -5, protein: 0, carbs: 0, fat: 0))
        }
        // A Food's nutrition comes from its Portion.
        #expect(throws: LogbookError.notAQuickAdd) {
            try logbook.updateLogEntry(logged.id, macros: Macros(calories: 100, protein: 1, carbs: 1, fat: 1))
        }
        let summary = try logbook.summary(for: logbook.today)
        #expect(summary.entries(in: .lunch) == [quickAdd])
        #expect(summary.entries(in: .breakfast) == [logged])
    }
}

extension QuickAddTests {
    @Test func aQuickAddKeepsTheExtraNutrientsItWasGiven() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T19:30:00-05:00")
        let macros = Macros(calories: 650, protein: 40, carbs: 55, fat: 28)

        let entry = try logbook.quickAdd(
            macros,
            name: "Chili",
            to: .dinner,
            on: logbook.today,
            fiber: 9,
            sugar: 7,
            sodium: 610,
            saturatedFat: 4.5
        )

        #expect(entry.nutrition == Nutrition(macros: macros, fiber: 9, sugar: 7, sodium: 610, saturatedFat: 4.5))
        #expect(try logbook.summary(for: logbook.today).entries(in: .dinner) == [entry])
    }

    @Test func aQuickAddWithOnlyExtraNutrientsCanBeLogged() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T19:30:00-05:00")

        let entry = try logbook.quickAdd(.zero, name: "Fiber drink", to: .snacks, on: logbook.today, fiber: 5)

        #expect(entry.nutrition == Nutrition(macros: .zero, fiber: 5))
    }

    @Test(arguments: [-1.0, .nan, .infinity])
    func quickAddRejectsUnreadableExtraNutrients(fiber: Double) throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T19:30:00-05:00")

        #expect(throws: LogbookError.invalidQuickAdd) {
            try logbook.quickAdd(
                Macros(calories: 650, protein: 40, carbs: 55, fat: 28),
                to: .dinner,
                on: logbook.today,
                fiber: fiber
            )
        }
        #expect(try logbook.summary(for: logbook.today).entries(in: .dinner).isEmpty)
    }
}

