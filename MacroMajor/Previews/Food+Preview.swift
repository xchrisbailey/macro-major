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

    /// Open Food Facts products as a scan caches them, for previews.
    static let previewYogurt = Food(
        reference: FoodReference(source: .openFoodFacts, identifier: "0894700010045"),
        name: "Plain Non-Fat Greek Yogurt (Chobani)",
        nutritionPer100Grams: Nutrition(
            macros: Macros(calories: 66, protein: 10, carbs: 4, fat: 0),
            fiber: 0,
            sugar: 4,
            sodium: 37
        ),
        measures: [Measure(name: "serving", grams: 150)]
    )

    static let previewNutella = Food(
        reference: FoodReference(source: .openFoodFacts, identifier: "3017624010701"),
        name: "Nutella (Ferrero)",
        nutritionPer100Grams: Nutrition(
            macros: Macros(calories: 539, protein: 6.3, carbs: 57.5, fat: 30.9),
            sugar: 56.3,
            sodium: 43,
            saturatedFat: 10.6
        ),
        measures: [Measure(name: "package", grams: 400)]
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

    static let previewOats = Food(
        reference: FoodReference(source: .generic, identifier: "173904"),
        name: "Cereals, oats, regular and quick, not fortified, dry",
        nutritionPer100Grams: Nutrition(
            macros: Macros(calories: 379, protein: 13.2, carbs: 67.7, fat: 6.5),
            fiber: 10.1,
            sugar: 1,
            sodium: 6
        ),
        measures: [Measure(name: "cup", grams: 81)]
    )
}
