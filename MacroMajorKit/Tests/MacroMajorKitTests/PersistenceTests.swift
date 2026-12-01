import Foundation
import MacroMajorKit
import Testing

struct PersistenceTests {
    @Test func logAndTargetsSurviveReopeningTheDatabase() throws {
        let directory = URL.temporaryDirectory.appending(path: "MacroMajorKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "user.sqlite")
        let clock = TestClock("2026-12-01T12:00:00-05:00")
        let targets = Targets(calories: 2200, protein: 160, carbs: 220, fat: 70)

        let entry: LogEntry
        do {
            let logbook = try Logbook.fixture(clock: clock, database: .open(at: url))
            try logbook.setTargets(targets, from: logbook.today)
            entry = try logbook.quickAdd(
                Macros(calories: 650, protein: 40, carbs: 55, fat: 28),
                name: "Burrito bowl",
                to: .lunch,
                on: logbook.today
            )
        }

        let reopened = try Logbook.fixture(clock: clock, database: .open(at: url))
        let summary = try reopened.summary(for: reopened.today)
        #expect(summary.entries(in: .lunch) == [entry])
        #expect(summary.targets == targets)
    }
}

struct SummaryUpdatesTests {
    @Test func summaryUpdatesFollowNewLogEntries() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        var updates = logbook.summaryUpdates(for: logbook.today).makeAsyncIterator()

        #expect(try await updates.next()?.totals == .zero)

        try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), to: .lunch, on: logbook.today)
        #expect(try await updates.next()?.totals == Macros(calories: 650, protein: 40, carbs: 55, fat: 28))
    }
}
