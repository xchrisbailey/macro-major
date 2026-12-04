import GRDB

/// Each Food the user has logged, with how often and the values from its latest Log entry.
struct HistoryRow: Decodable, FetchableRecord {
    // SQLite takes bare columns from the row holding MAX(loggedAt): the latest Log entry.
    static let sql = """
        SELECT foodSource, foodIdentifier, name, portionKind, portionAmount, portionMeasureName, portionMeasureGrams,
               calories, protein, carbs, fat, fiber, sugar, sodium, saturatedFat,
               COUNT(*) AS uses, MAX(loggedAt) AS lastLoggedAt
        FROM \(LogEntryRow.databaseTableName)
        WHERE foodSource IS NOT NULL AND foodIdentifier IS NOT NULL AND name IS NOT NULL
        GROUP BY foodSource, foodIdentifier
        """

    var foodSource: String
    var foodIdentifier: String
    var name: String
    var portionKind: String?
    var portionAmount: Double?
    var portionMeasureName: String?
    var portionMeasureGrams: Double?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double?
    var sugar: Double?
    var sodium: Double?
    var saturatedFat: Double?
    var uses: Int

    /// `nil` for a source this version of the app doesn't know.
    var reference: FoodReference? {
        FoodSource(rawValue: foodSource).map { FoodReference(source: $0, identifier: foodIdentifier) }
    }

    var genericID: Int64? {
        reference?.source == .generic ? Int64(foodIdentifier) : nil
    }

    private var measure: Measure? {
        guard let portionMeasureName, let portionMeasureGrams else { return nil }
        return Measure(name: portionMeasureName, grams: portionMeasureGrams)
    }

    /// The Food rebuilt from the latest Log entry's kept nutrition and Portion, with the
    /// Measure it was logged in, if any.
    var lastLoggedFood: Food? {
        guard let reference,
              let portionKind, let portionAmount,
              let portion = PortionColumns(kind: portionKind, amount: portionAmount, measure: measure).portion,
              portion.isValidAmount
        else { return nil }
        let nutrition = Nutrition(
            macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
            fiber: fiber,
            sugar: sugar,
            sodium: sodium,
            saturatedFat: saturatedFat
        )
        return Food(
            reference: reference,
            name: name,
            nutritionPer100Grams: nutrition.scaled(by: 100 / portion.grams),
            measures: measure.map { [$0] } ?? []
        )
    }
}
