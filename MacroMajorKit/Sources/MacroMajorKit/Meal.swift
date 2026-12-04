/// One of the four fixed slots in a Day.
public enum Meal: String, CaseIterable, Identifiable, Hashable, Sendable {
    // Raw values are stored in the user database; never rename them.
    case breakfast
    case lunch
    case dinner
    case snacks

    public var id: Self { self }
}
