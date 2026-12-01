import Foundation
import MacroMajorKit
import Testing

struct DayTotalsTests {
    @Test func totalsAddUpEveryMealOnTheDayOnly() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let today = logbook.today
        let yesterday = today.adding(days: -1, calendar: testCalendar)

        try logbook.quickAdd(Macros(calories: 400, protein: 30, carbs: 45, fat: 10), to: .breakfast, on: today)
        try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), to: .lunch, on: today)
        try logbook.quickAdd(Macros(calories: 120, protein: 3, carbs: 20, fat: 4.5), to: .snacks, on: today)
        try logbook.quickAdd(Macros(calories: 900, protein: 50, carbs: 80, fat: 40), to: .dinner, on: yesterday)

        let summary = try logbook.summary(for: today)
        #expect(summary.totals == Macros(calories: 1170, protein: 73, carbs: 120, fat: 42.5))
        #expect(summary.totals(in: .lunch) == Macros(calories: 650, protein: 40, carbs: 55, fat: 28))
        #expect(summary.totals(in: .dinner) == .zero)
        #expect(try logbook.summary(for: yesterday).totals == Macros(calories: 900, protein: 50, carbs: 80, fat: 40))
    }

    @Test func emptyDayTotalsZero() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")

        #expect(try logbook.summary(for: logbook.today).totals == .zero)
    }

    @Test func todayFollowsTheUsersTimeZoneNotUTC() throws {
        // 23:30 in New York is already 04:30 the next day in UTC.
        let clock = TestClock("2026-12-01T23:30:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)

        #expect(logbook.today == Day(year: 2026, month: 12, day: 1))

        clock.set("2026-12-02T00:05:00-05:00")
        #expect(logbook.today == Day(year: 2026, month: 12, day: 2))
    }
}
