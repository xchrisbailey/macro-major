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
