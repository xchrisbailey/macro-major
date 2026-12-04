/// The nutrition a Log entry keeps (ADR 0003): Macros plus the extra nutrients where known.
/// Fiber, sugar and saturated fat are grams; sodium is milligrams.
public struct Nutrition: Hashable, Sendable {
    public var macros: Macros
    public var fiber: Double?
    public var sugar: Double?
    public var sodium: Double?
    public var saturatedFat: Double?

    public init(
        macros: Macros,
        fiber: Double? = nil,
        sugar: Double? = nil,
        sodium: Double? = nil,
        saturatedFat: Double? = nil
    ) {
        self.macros = macros
        self.fiber = fiber
        self.sugar = sugar
        self.sodium = sodium
        self.saturatedFat = saturatedFat
    }
}
