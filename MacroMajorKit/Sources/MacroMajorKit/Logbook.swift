import Foundation
import GRDB

public enum LogbookError: Error, Hashable, Sendable {
    /// A Quick add needs some calories or Macros, none negative.
    case invalidQuickAdd
    /// Targets need calories above zero and no negative Macros.
    case invalidTargets
    /// The setup calculator needs an age from 13 to 120, a height and weight above zero,
    /// and a weekly rate above zero when losing or gaining.
    case invalidSetupAnswers
    /// Losing or gaining needs a weekly rate above zero.
    case invalidGoal
    /// A Macro split needs no negative values and a fat share under 100%.
    case invalidMacroSplit
    /// Targets can't follow the Goal without an Expenditure, which comes from the setup
    /// calculator.
    case expenditureUnknown
    /// Protein and the fat floor need a Trend weight or a weight from setup.
    case bodyWeightUnknown
    /// A Portion needs a weight above zero.
    case invalidPortion
    /// A Quick add has no Food, so there's no Portion to change.
    case quickAddHasNoPortion
    /// Only a Quick add's calories and Macros are typed in; a Food's come from its Portion.
    case notAQuickAdd
    /// The Log entry was deleted, possibly from another window.
    case logEntryNotFound
    /// A Saved meal needs a name and at least one item, each one something a person could eat.
    case invalidSavedMeal
    /// The Saved meal was deleted, possibly from another window.
    case savedMealNotFound
    /// Check-ins fall on a weekday from 1 (Sunday) to 7 (Saturday).
    case invalidCheckInWeekday
    /// The Check-in, or a later one, was already answered, possibly from another window.
    case checkInAlreadyAnswered
    /// A held Check-in has no Targets to accept.
    case checkInHasNoProposal
}

/// The app's way into the user's log: logging, Day summaries and Targets.
///
/// The clock and calendar are injected so Day boundaries are decided in one place and
/// tests can pin them.
public final class Logbook: Sendable {
    let database: UserDatabase
    public let calendar: Calendar
    let now: @Sendable () -> Date

    public init(
        database: UserDatabase,
        calendar: Calendar = .autoupdatingCurrent,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.database = database
        self.calendar = calendar
        self.now = now
    }

    /// The Day it is now, in the user's time zone.
    public var today: Day { Day(now(), calendar: calendar) }

    /// Logs calories and Macros typed in directly, with no Food, into `meal` on `day`.
    @discardableResult
    public func quickAdd(_ macros: Macros, name: String? = nil, to meal: Meal, on day: Day) throws -> LogEntry {
        guard macros.isValidAmount, macros != .zero else { throw LogbookError.invalidQuickAdd }
        let trimmedName = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = LogEntry(
            id: UUID(),
            day: day,
            meal: meal,
            food: nil,
            portion: nil,
            name: trimmedName?.isEmpty == false ? trimmedName : nil,
            nutrition: Nutrition(macros: macros),
            loggedAt: now()
        )
        try database.writer.write { db in
            try LogEntryRow(entry).insert(db)
        }
        return entry
    }

    /// Logs `portion` of `food` into `meal` on `day`. The entry keeps a copy of the Portion's
    /// nutrition (ADR 0003), so later changes to the Food never rewrite it. An Open Food Facts
    /// product found by name is kept on the phone from its first use, as a scanned one is.
    @discardableResult
    public func log(_ food: Food, portion: Portion, to meal: Meal, on day: Day) throws -> LogEntry {
        guard portion.isValidAmount else { throw LogbookError.invalidPortion }
        let entry = LogEntry(
            id: UUID(),
            day: day,
            meal: meal,
            food: food.reference,
            portion: portion,
            name: food.name,
            nutrition: food.nutrition(for: portion),
            loggedAt: now()
        )
        let now = entry.loggedAt
        try database.writer.write { db in
            try LogEntryRow(entry).insert(db)
            try Self.keepOpenFoodFactsProduct(food, at: now, in: db)
        }
        return entry
    }

    /// Sets the Targets that apply from `day` until the next change. Setting Targets again
    /// on the same Day replaces them; earlier Days keep theirs.
    public func setTargets(_ targets: Targets, from day: Day) throws {
        try database.writer.write { db in try Self.setTargets(targets, from: day, in: db) }
    }

    /// The Targets in effect on `day`, or `nil` before the user first set any.
    public func targets(on day: Day) throws -> Targets? {
        try database.writer.read { db in try Self.targets(on: day, in: db) }
    }

    public func summary(for day: Day) throws -> DaySummary {
        try database.writer.read { db in try Self.summary(for: day, in: db) }
    }

    /// The Day's summary now, then again whenever its Log entries or Targets change,
    /// whoever changed them.
    public func summaryUpdates(for day: Day) -> some AsyncSequence<DaySummary, any Error> & Sendable {
        ValueObservation
            .tracking { db in try Self.summary(for: day, in: db) }
            .removeDuplicates()
            .values(in: database.writer)
    }

    static func setTargets(_ targets: Targets, from day: Day, in db: Database) throws {
        guard targets.macros.isValidAmount, targets.macros.calories > 0 else {
            throw LogbookError.invalidTargets
        }
        try TargetsRow.filter(Column("effectiveFrom") == day.description).deleteAll(db)
        try TargetsRow(id: UUID(), effectiveFrom: day, targets: targets).insert(db)
    }

    static func targets(on day: Day, in db: Database) throws -> Targets? {
        try TargetsRow
            .filter(Column("effectiveFrom") <= day.description)
            .order(Column("effectiveFrom").desc)
            .fetchOne(db)?
            .targets
    }

    static func summary(for day: Day, in db: Database) throws -> DaySummary {
        try DaySummary(day: day, targets: targets(on: day, in: db), entries: entries(on: day, in: db), mark: mark(on: day, in: db))
    }

    /// The Day's Log entries in the order they were logged.
    static func entries(on day: Day, in db: Database) throws -> [LogEntry] {
        try LogEntryRow
            .filter(Column("day") == day.description)
            .order(Column("loggedAt"), Column.rowID)
            .fetchAll(db)
            .map { try $0.logEntry() }
    }
}
