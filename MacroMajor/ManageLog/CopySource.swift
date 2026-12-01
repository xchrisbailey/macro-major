import MacroMajorKit

/// What the user is copying to another Day: one Meal of a Day, or the whole Day.
enum CopySource: Hashable, Identifiable {
    case meal(Meal, Day)
    case day(Day)

    var id: Self { self }

    var day: Day {
        switch self {
        case .meal(_, let day), .day(let day): day
        }
    }
}
