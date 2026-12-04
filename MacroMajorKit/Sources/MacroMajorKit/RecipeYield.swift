import Foundation

/// How much a Recipe makes: a number of servings, the dish's weight once cooked, or both.
/// It needs at least one.
public struct RecipeYield: Hashable, Sendable {
    /// The dish is split into this many equal servings.
    public var servings: Double?
    /// The dish weighed this much once cooked, so grams are grams of the cooked dish. Without
    /// it, grams count the ingredients' weight before cooking.
    public var cookedGrams: Double?

    public init(servings: Double?, cookedGrams: Double?) {
        self.servings = servings
        self.cookedGrams = cookedGrams
    }

    public static func servings(_ servings: Double) -> RecipeYield {
        RecipeYield(servings: servings, cookedGrams: nil)
    }

    public static func cookedWeight(grams: Double) -> RecipeYield {
        RecipeYield(servings: nil, cookedGrams: grams)
    }

    /// Has servings, a cooked weight or both, each a number above zero.
    public var isValid: Bool {
        let given = [servings, cookedGrams].compactMap(\.self)
        return !given.isEmpty && given.allSatisfy { $0.isFinite && $0 > 0 }
    }
}
