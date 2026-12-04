import Foundation

/// One food the language model found in a Text log sentence, as the user wrote it. It never
/// carries nutrition (ADR 0004); every number comes from the Food it's matched to.
public struct TextLogItem: Hashable, Sendable {
    /// The food's name without quantity or unit, such as "sourdough bread".
    public var name: String
    public var quantity: Double
    /// The unit as written ("g", "cups", "slice"), or empty for a bare count.
    public var unit: String
    /// How it was prepared ("fried", "chopped"), or empty.
    public var preparation: String
    /// The Meal the sentence put it in ("for breakfast"), if it said.
    public var meal: Meal?

    public init(name: String, quantity: Double, unit: String = "", preparation: String = "", meal: Meal? = nil) {
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.preparation = preparation
        self.meal = meal
    }
}
