import Foundation
import MacroMajorKit
import Testing

struct LoggedDayTests {
    let snack = Macros(calories: 300, protein: 10, carbs: 40, fat: 10)

    @Test func aDayWithEntriesIsLoggedUntilMarkedIncomplete() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let day = logbook.today
        try logbook.quickAdd(snack, to: .snacks, on: day)
        #expect(try logbook.summary(for: day).isLoggedDay)

        try logbook.markDay(day, as: .incomplete)

        let summary = try logbook.summary(for: day)
        #expect(summary.mark == .incomplete)
        #expect(!summary.isLoggedDay)
    }

    @Test func anEmptyDayIsLoggedOnlyWhenMarkedComplete() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let day = logbook.today
        #expect(try !logbook.summary(for: day).isLoggedDay)

        try logbook.markDay(day, as: .complete)

        let summary = try logbook.summary(for: day)
        #expect(summary.mark == .complete)
        #expect(summary.isLoggedDay)
    }

    @Test func clearingTheMarkGoesBackToTheEntriesDecidingIt() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let day = logbook.today
        try logbook.quickAdd(snack, to: .snacks, on: day)
        try logbook.markDay(day, as: .incomplete)

        try logbook.markDay(day, as: nil)

        let summary = try logbook.summary(for: day)
        #expect(summary.mark == nil)
        #expect(summary.isLoggedDay)
    }

    @Test func aMarkBelongsToItsDayOnly() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let yesterday = logbook.today.adding(days: -1, calendar: logbook.calendar)

        try logbook.markDay(yesterday, as: .complete)

        #expect(try logbook.summary(for: logbook.today).mark == nil)
        #expect(try logbook.summary(for: yesterday).mark == .complete)
    }
}
