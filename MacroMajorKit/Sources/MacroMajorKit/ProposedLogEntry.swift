import Foundation

/// One proposed Log entry: the item as written, the Food it matched and the Portion resolved
/// against that Food's Measures. `food` is `nil` when nothing matched well enough, and
/// `portion` is `nil` when the item's unit isn't one the Food can be counted in.
public struct ProposedLogEntry: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let item: TextLogItem
    public private(set) var food: Food?
    public var portion: Portion?
    public var meal: Meal

    /// Proposes `food` for `item`, resolving its Portion; `nil` flags the item as unmatched.
    public init(item: TextLogItem, food: Food?, meal: Meal) {
        id = UUID()
        self.item = item
        self.food = food
        self.meal = meal
        portion = food.flatMap { TextLog.portion(for: item, of: $0) }
    }

    /// Matches the entry to `food` instead, resolving the item's quantity and unit against it.
    public mutating func choose(_ food: Food) {
        self.food = food
        portion = TextLog.portion(for: item, of: food)
    }

    /// The nutrition the entry would log, from its Food; `nil` until it's ready.
    public var nutrition: Nutrition? {
        guard let food, let portion, portion.isValidAmount else { return nil }
        return food.nutrition(for: portion)
    }

    /// Has a Food and a Portion, so it can be logged.
    public var isReady: Bool { nutrition != nil }
}
