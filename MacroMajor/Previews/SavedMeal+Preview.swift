import MacroMajorKit

extension SavedMeal {
    /// A Saved meal with a Food in grams, a Food in a Measure and a Quick add, for previews.
    static let previewBreakfast = SavedMeal(
        name: "Weekday breakfast",
        items: [
            SavedMeal.Item(food: .previewBanana, portion: .grams(120)),
            SavedMeal.Item(food: .previewHummus, portion: .measure(Measure(name: "tablespoon", grams: 16.95), count: 2)),
            SavedMeal.Item(quickAdd: Macros(calories: 120, protein: 24, carbs: 3, fat: 1.5), name: "Whey shake"),
        ]
    )
}

extension Logbook {
    /// The preview Logbook plus two Saved meals, one saved from its lunch, for previews.
    static func previewWithSavedMeals() -> Logbook {
        let logbook = Logbook.preview()
        do {
            try logbook.createSavedMeal(named: SavedMeal.previewBreakfast.name, items: SavedMeal.previewBreakfast.items)
            let lunch = try logbook.summary(for: logbook.today).entries(in: .lunch)
            try logbook.createSavedMeal(named: "Hummus plate", items: lunch.map(SavedMeal.Item.init))
            return logbook
        } catch {
            fatalError("Couldn't build the preview Saved meals: \(error)")
        }
    }
}
