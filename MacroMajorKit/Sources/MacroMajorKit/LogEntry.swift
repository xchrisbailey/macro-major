import Foundation

/// Where a Food's nutrition comes from.
public enum FoodSource: String, Hashable, Sendable {
    // Raw values are stored in the user database; never rename them.
    case generic
    case branded
    case openFoodFacts
    case custom
    case recipe
}

/// A Food in any of the databases: its source plus a stable identifier within it
/// (USDA FDC id, barcode or UUID).
public struct FoodReference: Hashable, Sendable {
    public var source: FoodSource
    public var identifier: String

    public init(source: FoodSource, identifier: String) {
        self.source = source
        self.identifier = identifier
    }
}

/// One Food at one Portion in one Meal, keeping the nutrition it had when it was logged.
/// A Quick add is a Log entry with no Food.
public struct LogEntry: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var day: Day
    public var meal: Meal
    public var food: FoodReference?
    /// How much was eaten; `nil` for a Quick add.
    public var portion: Portion?
    /// What the user called it; for a Quick add this is optional.
    public var name: String?
    public var nutrition: Nutrition
    public var loggedAt: Date

    public var isQuickAdd: Bool { food == nil }
}
