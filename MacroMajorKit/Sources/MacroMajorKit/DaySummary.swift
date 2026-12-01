/// One Day's Log entries by Meal, with their totals and what's left of the Day's Targets.
public struct DaySummary: Hashable, Sendable {
    public let day: Day
    /// The Targets in effect on the Day, if the user has set any yet.
    public let targets: Targets?
    /// The sum of every Log entry on the Day.
    public let totals: Macros
    private let entriesByMeal: [Meal: [LogEntry]]

    init(day: Day, targets: Targets?, entries: [LogEntry]) {
        self.day = day
        self.targets = targets
        entriesByMeal = Dictionary(grouping: entries, by: \.meal)
        totals = entries.reduce(.zero) { $0 + $1.nutrition.macros }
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
