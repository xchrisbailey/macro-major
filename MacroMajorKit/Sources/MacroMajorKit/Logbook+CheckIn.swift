import Foundation
import GRDB

extension Logbook {
    /// Where the user stands with Check-ins today: waiting for the first, one due (today's
    /// or the latest one missed), or up to date.
    public func checkInStatus() throws -> CheckInStatus {
        let today = today
        let calendar = calendar
        return try database.writer.read { db in try Self.checkInStatus(today: today, in: db, calendar: calendar) }
    }

    /// The Check-in status now, then again whenever anything it depends on changes.
    public func checkInStatusUpdates() -> some AsyncSequence<CheckInStatus, any Error> & Sendable {
        let calendar = calendar
        let now = now
        return ValueObservation
            .tracking { db in try Self.checkInStatus(today: Day(now(), calendar: calendar), in: db, calendar: calendar) }
            .removeDuplicates()
            .values(in: database.writer)
    }

    /// Accepts the Check-in's proposal: saves its Expenditure, sets its Targets from today
    /// and records the answer. Returns the new Targets.
    @discardableResult
    public func accept(_ checkIn: CheckIn) throws -> Targets {
        guard case .proposal(let proposal) = checkIn.outcome else { throw LogbookError.checkInHasNoProposal }
        let today = today
        try database.writer.write { db in
            try Self.record(checkIn, decision: .accepted, answeredOn: today, in: db)
            try SettingRow.save(proposal.expenditure, forKey: SettingRow.expenditureKey, in: db)
            try Self.setTargets(proposal.targets, from: today, in: db)
        }
        return proposal.targets
    }

    /// Declines the Check-in's Targets, keeping the current ones, and records the answer.
    /// The new Expenditure is still saved: it's what the data says the user burns, and the
    /// next Check-in and any Goal change start from it. Declining a held Check-in records
    /// that it was held.
    public func decline(_ checkIn: CheckIn) throws {
        let today = today
        try database.writer.write { db in
            switch checkIn.outcome {
            case .proposal(let proposal):
                try Self.record(checkIn, decision: .declined, answeredOn: today, in: db)
                try SettingRow.save(proposal.expenditure, forKey: SettingRow.expenditureKey, in: db)
            case .held:
                try Self.record(checkIn, decision: .held, answeredOn: today, in: db)
            }
        }
    }

    /// The weekday Check-ins fall on (1 = Sunday … 7 = Saturday, as `Calendar` counts), or
    /// `nil` before Check-ins have a start Day. Until the user picks one it's the start Day's.
    public func checkInWeekday() throws -> Int? {
        let calendar = calendar
        return try database.writer.read { db in try Self.checkInWeekday(in: db, calendar: calendar) }
    }

    /// Moves Check-ins to `weekday` (1 = Sunday … 7 = Saturday). The next one is the first
    /// such weekday at least 7 days after the last.
    public func setCheckInWeekday(_ weekday: Int) throws {
        guard (1...7).contains(weekday) else { throw LogbookError.invalidCheckInWeekday }
        try database.writer.write { db in
            try SettingRow.save(weekday, forKey: SettingRow.checkInWeekdayKey, in: db)
        }
    }

    static func checkInWeekday(in db: Database, calendar: Calendar) throws -> Int? {
        if let weekday = try SettingRow.load(Int.self, forKey: SettingRow.checkInWeekdayKey, in: db) {
            return weekday
        }
        return try checkInStartDay(in: db).map { $0.weekday(in: calendar) }
    }

    /// The Day Check-ins count from: setup's, or without setup the first Log entry's. Setup
    /// run again after a Check-in keeps the earlier start (`StoredSetup.checkInStartDay`).
    static func checkInStartDay(in db: Database) throws -> Day? {
        if let setup = try SettingRow.load(StoredSetup.self, forKey: SettingRow.setupKey, in: db) {
            return Day(iso8601: setup.checkInStartDay ?? setup.day)
        }
        let first = try String.fetchOne(db, sql: "SELECT MIN(day) FROM \(LogEntryRow.databaseTableName)")
        return first.flatMap(Day.init(iso8601:))
    }

    static func checkInStatus(today: Day, in db: Database, calendar: Calendar) throws -> CheckInStatus {
        guard let schedule = try CheckInSchedule.fetch(in: db, calendar: calendar) else { return .notStarted }
        switch schedule.timing(today: today, calendar: calendar) {
        case .due(let day):
            return try .due(checkIn(
                on: day,
                startDay: schedule.startDay,
                previousExpenditure: schedule.previousExpenditure,
                today: today,
                in: db,
                calendar: calendar
            ))
        case .upcoming(let next):
            if let last = schedule.last {
                return .upToDate(last: last, next: next)
            }
            return .waiting(until: next)
        }
    }

    /// Works out the Check-in for `day` from the Days before it. Targets, the Goal and body
    /// weight are today's, since accepting sets Targets from today.
    static func checkIn(
        on day: Day,
        startDay: Day,
        previousExpenditure: Double?,
        today: Day,
        in db: Database,
        calendar: Calendar
    ) throws -> CheckIn {
        let end = day.adding(days: -1, calendar: calendar)
        let weekStart = day.adding(days: -7, calendar: calendar)
        let windowStart = max(day.adding(days: -CheckIn.windowLength, calendar: calendar), startDay)
        let intake = try LoggedDayIntake.fetch(from: min(windowStart, weekStart), through: end, in: db)
        let recentLoggedDays = intake.keys.count { $0 >= weekStart }
        let recentWeighInDays = try WeighInRow
            .filter(Column("day") >= weekStart.description && Column("day") <= end.description)
            .select(Column("day"))
            .distinct()
            .fetchCount(db)

        var reasons: [CheckIn.HoldReason] = []
        if recentLoggedDays < CheckIn.minimumLoggedDays {
            reasons.append(.tooFewLoggedDays(recentLoggedDays))
        }
        if recentWeighInDays < CheckIn.minimumWeighInDays {
            reasons.append(.tooFewWeighIns(recentWeighInDays))
        }
        func held(_ reasons: [CheckIn.HoldReason]) -> CheckIn {
            CheckIn(day: day, recentLoggedDays: recentLoggedDays, recentWeighInDays: recentWeighInDays, outcome: .held(reasons))
        }
        guard reasons.isEmpty else { return held(reasons) }

        // Trend weight from the Day before the window, or from its first Weigh-in when the
        // trend starts inside it (as it does at setup).
        let history = try weightHistory(through: end, in: db, calendar: calendar)
        let baselineDay = windowStart.adding(days: -1, calendar: calendar)
        guard let endTrend = history.trendWeight(on: end),
              let baseline = history.trendWeight(on: baselineDay).map({ (baselineDay, $0) })
                ?? history.trend.first(where: { $0.day >= windowStart }).map({ ($0.day, $0.weight) })
        else { return held([.tooFewWeighIns(recentWeighInDays)]) }
        let trendChangeDays = baseline.0.days(until: end, calendar: calendar)
        // Unreachable with Weigh-ins on 3 Days, but a zero span would divide by zero.
        guard trendChangeDays > 0 else { return held([.tooFewWeighIns(recentWeighInDays)]) }

        let windowIntake = intake.filter { $0.key >= windowStart }
        let averageIntake = windowIntake.values.reduce(0, +) / Double(windowIntake.count)
        let trendChange = endTrend.converted(to: .kilograms) - baseline.1.converted(to: .kilograms)
        let estimatedExpenditure = averageIntake
            - trendChange.value * Goal.kilocaloriesPerKilogram / Double(trendChangeDays)
        let expenditure = previousExpenditure
            .map { $0 + CheckIn.blendWeight * (estimatedExpenditure - $0) }
            .map { $0.rounded() }
            ?? estimatedExpenditure.rounded()

        let currentTargets = try targets(on: today, in: db)
        let goal = try goal(in: db) ?? .maintain
        let uncappedCalories = expenditure + goal.dailyEnergyChange
        var cappedCalories = uncappedCalories
        if let current = currentTargets?.macros.calories {
            cappedCalories = min(max(uncappedCalories, current - CheckIn.maximumCalorieChange), current + CheckIn.maximumCalorieChange)
        }
        // The floor comes after the cap, so a target under the floor can rise by more than 200.
        let calorieTarget = try CalorieTarget(
            proposed: cappedCalories,
            restingEnergy: restingEnergy(on: today, in: db, calendar: calendar)
        )
        let targets = try macroSplit(in: db).targets(
            calories: calorieTarget.calories,
            bodyWeight: bodyWeight(on: today, in: db, calendar: calendar)
        )
        let proposal = CheckIn.Proposal(
            window: windowStart...end,
            windowDays: windowStart.days(until: end, calendar: calendar) + 1,
            loggedDays: windowIntake.count,
            averageIntake: averageIntake,
            trendChange: trendChange,
            trendChangeDays: trendChangeDays,
            estimatedExpenditure: estimatedExpenditure,
            previousExpenditure: previousExpenditure,
            expenditure: expenditure,
            currentTargets: currentTargets,
            uncappedCalories: uncappedCalories,
            calorieTarget: calorieTarget,
            targets: targets
        )
        return CheckIn(day: day, recentLoggedDays: recentLoggedDays, recentWeighInDays: recentWeighInDays, outcome: .proposal(proposal))
    }

    static func record(_ checkIn: CheckIn, decision: CheckInDecision, answeredOn: Day, in db: Database) throws {
        guard try CheckInRow.filter(Column("day") >= checkIn.day.description).fetchCount(db) == 0 else {
            throw LogbookError.checkInAlreadyAnswered
        }
        try CheckInRow(id: UUID(), checkIn: checkIn, decision: decision, answeredOn: answeredOn).insert(db)
    }
}

/// Calories on each Logged day in a range, keyed by Day; Days that aren't Logged days are
/// left out.
enum LoggedDayIntake {
    static func fetch(from start: Day, through end: Day, in db: Database) throws -> [Day: Double] {
        let range = [start.description, end.description]
        let totals = try Row.fetchAll(
            db,
            sql: "SELECT day, SUM(calories) AS calories FROM logEntry WHERE day BETWEEN ? AND ? GROUP BY day",
            arguments: StatementArguments(range)
        )
        let marks = try DayMarkRow
            .filter(Column("day") >= start.description && Column("day") <= end.description)
            .fetchAll(db)
        var intake: [Day: Double] = [:]
        for row in totals {
            guard let day = Day(iso8601: row["day"]) else { continue }
            intake[day] = row["calories"]
        }
        for mark in marks {
            guard let day = Day(iso8601: mark.day) else { continue }
            switch DayMark(rawValue: mark.mark) {
            case .incomplete: intake[day] = nil
            case .complete: intake[day] = intake[day] ?? 0
            case nil: break
            }
        }
        return intake
    }
}

/// When Check-ins fall, without the data they look at: cheap enough to work out on every
/// change to the log, as reminders do.
struct CheckInSchedule {
    /// Setup's Day, or without setup the first Log entry's.
    let startDay: Day
    /// `nil` until setup or a Check-in has estimated one.
    let previousExpenditure: Double?
    /// 1 = Sunday … 7 = Saturday.
    let weekday: Int
    let last: CheckInRecord?

    enum Timing: Equatable {
        /// A Check-in is due for this Day (today or the latest one missed).
        case due(Day)
        /// None is due; the next falls on this Day.
        case upcoming(Day)
    }

    /// `nil` before setup and the first Log entry.
    static func fetch(in db: Database, calendar: Calendar) throws -> CheckInSchedule? {
        guard let startDay = try Logbook.checkInStartDay(in: db),
              let weekday = try Logbook.checkInWeekday(in: db, calendar: calendar)
        else { return nil }
        let previousExpenditure = try SettingRow.load(Double.self, forKey: SettingRow.expenditureKey, in: db)
        let last = try CheckInRow.order(Column("day").desc).fetchOne(db)?.record()
        return CheckInSchedule(startDay: startDay, previousExpenditure: previousExpenditure, weekday: weekday, last: last)
    }

    func timing(today: Day, calendar: Calendar) -> Timing {
        var earliest = startDay.adding(days: CheckIn.firstCheckInWait, calendar: calendar)
        if let last {
            earliest = max(earliest, last.day.adding(days: 7, calendar: calendar))
        }
        // The latest chosen weekday that's due, so a missed Check-in waits for the next launch
        // and several missed weeks become one.
        let latestWeekday = today.adding(days: -((today.weekday(in: calendar) - weekday + 7) % 7), calendar: calendar)
        if latestWeekday >= earliest {
            return .due(latestWeekday)
        }
        return .upcoming(nextWeekday(onOrAfter: earliest, calendar: calendar))
    }

    func nextWeekday(onOrAfter day: Day, calendar: Calendar) -> Day {
        day.adding(days: (weekday - day.weekday(in: calendar) + 7) % 7, calendar: calendar)
    }
}

extension Day {
    /// 1 = Sunday … 7 = Saturday, as `Calendar` counts.
    func weekday(in calendar: Calendar) -> Int {
        calendar.component(.weekday, from: startDate(in: calendar))
    }

    func days(until other: Day, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: startDate(in: calendar), to: other.startDate(in: calendar)).day ?? 0
    }
}
