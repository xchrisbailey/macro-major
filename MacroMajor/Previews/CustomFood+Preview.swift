import MacroMajorKit

extension CustomFood {
    /// A Custom food typed per serving from a label, with every nutrient, for previews.
    static let previewProteinBar = CustomFood(
        name: "Protein bar, peanut butter",
        basis: .serving(Measure(name: "bar", grams: 60)),
        nutrition: Nutrition(
            macros: Macros(calories: 240, protein: 20, carbs: 24, fat: 9),
            fiber: 6,
            sugar: 3,
            sodium: 180,
            saturatedFat: 4.5
        ),
        measures: [Measure(name: "half bar", grams: 30)]
    )

    /// A Custom food typed per 100 g with a slice Measure and no extra nutrients, for previews.
    static let previewSourdough = CustomFood(
        name: "Bakery sourdough",
        basis: .per100Grams,
        nutrition: Nutrition(macros: Macros(calories: 250, protein: 9, carbs: 48, fat: 1.5)),
        measures: [Measure(name: "slice", grams: 38)]
    )
}
