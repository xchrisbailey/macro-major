import Foundation
import MacroMajorKit
import Testing

struct TargetsTests {
    @Test func withoutTargetsThereIsNothingLeftToShow() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")

        let summary = try logbook.summary(for: logbook.today)
        #expect(summary.targets == nil)
        #expect(summary.remaining == nil)
    }

    @Test func remainingIsTargetsMinusWhatWasLogged() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        try logbook.setTargets(Targets(calories: 2200, protein: 160, carbs: 220, fat: 70), from: logbook.today)

        try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), to: .lunch, on: logbook.today)
        try logbook.quickAdd(Macros(calories: 400, protein: 30, carbs: 45, fat: 10), to: .breakfast, on: logbook.today)

        let summary = try logbook.summary(for: logbook.today)
        #expect(summary.targets == Targets(calories: 2200, protein: 160, carbs: 220, fat: 70))
        #expect(summary.remaining == Macros(calories: 1150, protein: 90, carbs: 120, fat: 32))
    }

    @Test func goingOverATargetLeavesANegativeRemainder() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        try logbook.setTargets(Targets(calories: 1800, protein: 150, carbs: 150, fat: 60), from: logbook.today)

        try logbook.quickAdd(Macros(calories: 1950, protein: 90, carbs: 200, fat: 85), to: .dinner, on: logbook.today)

        #expect(try logbook.summary(for: logbook.today).remaining == Macros(calories: -150, protein: 60, carbs: -50, fat: -25))
    }

    @Test func targetsApplyFromTheirDayOnwardWithoutRewritingEarlierDays() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let first = Day(year: 2026, month: 12, day: 1)
        let original = Targets(calories: 2200, protein: 160, carbs: 220, fat: 70)
        let revised = Targets(calories: 2000, protein: 160, carbs: 180, fat: 65)

        try logbook.setTargets(original, from: first)
        try logbook.setTargets(revised, from: first.adding(days: 2, calendar: testCalendar))

        #expect(try logbook.targets(on: first.adding(days: -1, calendar: testCalendar)) == nil)
        #expect(try logbook.targets(on: first) == original)
        #expect(try logbook.targets(on: first.adding(days: 1, calendar: testCalendar)) == original)
        #expect(try logbook.targets(on: first.adding(days: 2, calendar: testCalendar)) == revised)
        #expect(try logbook.targets(on: first.adding(days: 30, calendar: testCalendar)) == revised)
    }

    @Test func settingTargetsAgainOnTheSameDayReplacesThem() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let corrected = Targets(calories: 2100, protein: 170, carbs: 200, fat: 70)

        try logbook.setTargets(Targets(calories: 2200, protein: 160, carbs: 220, fat: 70), from: logbook.today)
        try logbook.setTargets(corrected, from: logbook.today)

        #expect(try logbook.targets(on: logbook.today) == corrected)
    }
}

extension TargetsTests {
    @Test(arguments: [
        Targets(calories: 0, protein: 150, carbs: 200, fat: 60),
        Targets(calories: 2000, protein: -1, carbs: 200, fat: 60),
        Targets(calories: .nan, protein: 150, carbs: 200, fat: 60),
    ])
    func targetsNeedPositiveCaloriesAndNoNegativeMacros(targets: Targets) throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")

        #expect(throws: LogbookError.invalidTargets) {
            try logbook.setTargets(targets, from: logbook.today)
        }
        #expect(try logbook.targets(on: logbook.today) == nil)
    }
}
