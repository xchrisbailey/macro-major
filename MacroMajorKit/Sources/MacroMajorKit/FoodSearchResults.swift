import GRDB

/// Search results in the order the app shows them: the user's Saved meals and history, then
/// Generic foods, then Branded foods.
public struct FoodSearchResults: Hashable, Sendable {
    public var savedMeals: [SavedMeal] = []
    public var history: [Food]
    public var genericFoods: [Food]
    public var brandedFoods: [Food] = []

    public static let empty = FoodSearchResults(history: [], genericFoods: [])

    public var isEmpty: Bool { savedMeals.isEmpty && foodGroups.isEmpty }

    /// The groups of Foods that found anything, in the order the app shows them.
    public var foodGroups: [FoodGroup] {
        FoodGroup.Kind.allCases.compactMap { kind in
            let foods = switch kind {
            case .history: history
            case .genericFoods: genericFoods
            case .brandedFoods: brandedFoods
            }
            return foods.isEmpty ? nil : FoodGroup(kind: kind, foods: foods)
        }
    }

    /// The top Food result, ignoring Saved meals.
    public var firstFood: Food? { foodGroups.first?.foods.first }

    /// One group of Foods in the results, such as the user's history or Generic foods.
    public struct FoodGroup: Hashable, Sendable, Identifiable {
        /// In the order the app shows them.
        public enum Kind: Int, CaseIterable, Hashable, Sendable {
            case history
            case genericFoods
            case brandedFoods
        }

        public let kind: Kind
        public let foods: [Food]

        public var id: Kind { kind }
    }
}
