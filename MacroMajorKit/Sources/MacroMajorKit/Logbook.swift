import Foundation
import GRDB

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
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.database = database
        self.calendar = calendar
        self.now = now
    }

    /// The Day it is now, in the user's time zone.
    public var today: Day { Day(now(), calendar: calendar) }

    /// Logs calories and Macros typed in directly, with no Food, into `meal` on `day`.
    /// Extra nutrients, such as a Log link's fiber or sodium, are kept when given.
    @discardableResult
    public func quickAdd(
        _ macros: Macros,
        name: String? = nil,
        to meal: Meal,
        on day: Day,
        fiber: Double? = nil,
        sugar: Double? = nil,
        sodium: Double? = nil,
        saturatedFat: Double? = nil
    ) throws -> LogEntry {
        let nutrition = Nutrition(macros: macros, fiber: fiber, sugar: sugar, sodium: sodium, saturatedFat: saturatedFat)
        guard nutrition.hasValidAmounts, nutrition.hasSomeNutrition else { throw LogbookError.invalidQuickAdd }
        let trimmedName = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = LogEntry(
            id: UUID(),
            day: day,
            meal: meal,
            food: nil,
            portion: nil,
            name: trimmedName?.isEmpty == false ? trimmedName : nil,
            nutrition: nutrition,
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
