import Foundation
import MacroMajorKit
import Synchronization

extension Logbook {
    /// A throwaway Logbook set up 15 days ago with two weeks of logging and Weigh-ins, so
    /// yesterday's Check-in is due. `logsEveryDay: false` logs every third Day only, so the
    /// Check-in is held.
    static func previewWithCheckIn(logsEveryDay: Bool = true) -> Logbook {
        do {
            let clock = PreviewClock(Date.now.addingTimeInterval(-15 * 24 * 60 * 60))
            let logbook = Logbook(database: try .inMemory(), now: { clock.now })
            let setupDay = logbook.today
            try logbook.completeSetup(
                SetupAnswers(
                    sex: .male,
                    age: 30,
                    height: Measurement(value: 180, unit: .centimeters),
                    weight: Measurement(value: 84, unit: .kilograms),
                    activityLevel: .moderatelyActive,
                    goal: Goal(.lose, weeklyRate: Measurement(value: 0.5, unit: .kilograms)),
                    unitSystem: .metric
                )
            )
            for offset in 0..<14 where logsEveryDay || offset % 3 == 0 {
                let day = setupDay.adding(days: offset, calendar: logbook.calendar)
                let morning = logbook.calendar.date(byAdding: .hour, value: 7, to: day.startDate(in: logbook.calendar)) ?? .now
                try logbook.quickAdd(Macros(calories: 2350 + Double(offset % 4) * 40, protein: 170, carbs: 230, fat: 70), to: .lunch, on: day)
                try logbook.logWeighIn(Measurement(value: 84 - Double(offset) * 0.08, unit: .kilograms), at: morning)
            }
            clock.set(.now)
            return logbook
        } catch {
            fatalError("Couldn't build the preview Logbook: \(error)")
        }
    }
}

/// A movable clock, so preview data can be logged in the past.
nonisolated private final class PreviewClock: Sendable {
    private let current: Mutex<Date>

    init(_ date: Date) { current = Mutex(date) }

    var now: Date { current.withLock { $0 } }

    func set(_ date: Date) { current.withLock { $0 = date } }
}
