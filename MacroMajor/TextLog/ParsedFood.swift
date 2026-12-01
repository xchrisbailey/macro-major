import FoundationModels

/// One food from a Text log sentence, as written.
@Generable(description: "One food or drink someone ate, as they wrote it")
nonisolated struct ParsedFood {
    @Guide(description: "The food's name only, without quantity, unit or preparation, such as 'sourdough bread', 'egg' or 'flat white'")
    var name: String

    @Guide(description: "How many or how much was eaten; 1 when not stated, 0.5 for 'half'", .range(0...1000))
    var quantity: Double

    @Guide(description: "The unit exactly as written, such as g, oz, cup, tbsp, slice or medium; empty for a plain count like '2 eggs'")
    var unit: String

    @Guide(description: "How it was prepared, such as fried, boiled or chopped; empty if not stated")
    var preparation: String

    @Guide(description: "The meal the sentence puts this food in, or none", .anyOf(["breakfast", "lunch", "dinner", "snacks", "none"]))
    var meal: String
}
