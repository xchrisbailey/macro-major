import Foundation
import MacroMajorKit
import Synchronization

/// A fixed time zone well away from UTC, so Day boundaries are exercised rather than assumed.
let testCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    return calendar
}()

func date(_ iso8601: String) -> Date {
    try! Date(iso8601, strategy: .iso8601)
}

/// A clock the test can move forward.
final class TestClock: Sendable {
    private let current: Mutex<Date>

    init(_ iso8601: String) { current = Mutex(date(iso8601)) }

    var now: Date { current.withLock { $0 } }

    func set(_ iso8601: String) { current.withLock { $0 = date(iso8601) } }
}

extension Logbook {
    static func fixture(now iso8601: String) throws -> Logbook {
        try fixture(clock: TestClock(iso8601))
    }

    static func fixture(clock: TestClock, database: UserDatabase? = nil) throws -> Logbook {
        try Logbook(database: database ?? .inMemory(), calendar: testCalendar, now: { clock.now })
    }
}
