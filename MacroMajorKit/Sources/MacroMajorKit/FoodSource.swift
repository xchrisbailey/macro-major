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
