import Foundation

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
