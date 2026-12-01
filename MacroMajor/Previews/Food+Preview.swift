import MacroMajorKit

extension Food {
    /// Generic foods with USDA's values, for previews.
    static let previewHummus = Food(
        reference: FoodReference(source: .generic, identifier: "321358"),
        name: "Hummus, commercial",
        nutritionPer100Grams: Nutrition(
            macros: Macros(calories: 229, protein: 7.35, carbs: 14.9, fat: 17.1),
            fiber: 5.4,
            sugar: 0.34,
            sodium: 426,
            saturatedFat: 2.3
        ),
        measures: [Measure(name: "tablespoon", grams: 16.95)]
    )

    static let previewBanana = Food(
        reference: FoodReference(source: .generic, identifier: "1105314"),
        name: "Bananas, ripe and slightly ripe, raw",
        nutritionPer100Grams: Nutrition(
            macros: Macros(calories: 97, protein: 0.74, carbs: 23, fat: 0.29),
            fiber: 1.7,
            sugar: 15.8,
            sodium: 1
        ),
        measures: [Measure(name: "medium (7\" to 7-7/8\" long)", grams: 118)]
    )
}
