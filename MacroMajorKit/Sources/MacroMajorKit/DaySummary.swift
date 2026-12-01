/// One Day's Log entries by Meal, with their totals and what's left of the Day's Targets.
public struct DaySummary: Hashable, Sendable {
    public let day: Day
    /// The Targets in effect on the Day, if the user has set any yet.
    public let targets: Targets?
    /// The sum of every Log entry on the Day.
    public let totals: Macros
    /// What the user marked the Day as, if anything.
    public let mark: DayMark?
    private let entriesByMeal: [Meal: [LogEntry]]

    init(day: Day, targets: Targets?, entries: [LogEntry], mark: DayMark?) {
        self.day = day
        self.targets = targets
        self.mark = mark
        entriesByMeal = Dictionary(grouping: entries, by: \.meal)
        totals = entries.reduce(.zero) { $0 + $1.nutrition.macros }
    }

    /// Whether the Day counts toward Expenditure: it has Log entries and isn't marked
    /// incomplete, or it has none and is marked complete (a fasting day).
    public var isLoggedDay: Bool {
        isEmpty ? mark == .complete : mark != .incomplete
    }

    /// How many Log entries the Day has, across every Meal.
    public var entryCount: Int {
        entriesByMeal.values.reduce(0) { $0 + $1.count }
    }

    public var isEmpty: Bool { entryCount == 0 }

    /// What's left of the Targets after everything logged; negative once a target is passed.
    public var remaining: Macros? {
        targets.map { $0.macros - totals }
    }

    /// The Meal's Log entries in the order they were logged.
    public func entries(in meal: Meal) -> [LogEntry] {
        entriesByMeal[meal] ?? []
    }

    public func totals(in meal: Meal) -> Macros {
        entries(in: meal).reduce(.zero) { $0 + $1.nutrition.macros }
    }
}
