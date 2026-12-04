import Foundation
import GRDB

struct SavedMealItemRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "savedMealItem"
    // GRDB reads this function, not a static property of the same name.
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy { .lowercaseString }

    var id: UUID
    var savedMealId: UUID
    var position: Int
    var foodSource: String?
    var foodIdentifier: String?
    var name: String?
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

    init(_ item: SavedMeal.Item, savedMealId: UUID, position: Int) {
        id = item.id
        self.savedMealId = savedMealId
        self.position = position
        foodSource = item.food?.source.rawValue
        foodIdentifier = item.food?.identifier
        let portion = item.portion.map(PortionColumns.init)
        portionKind = portion?.kind
        portionAmount = portion?.amount
        portionMeasureName = portion?.measure?.name
        portionMeasureGrams = portion?.measure?.grams
        name = item.name
        calories = item.nutrition.macros.calories
        protein = item.nutrition.macros.protein
        carbs = item.nutrition.macros.carbs
        fat = item.nutrition.macros.fat
        fiber = item.nutrition.fiber
        sugar = item.nutrition.sugar
        sodium = item.nutrition.sodium
        saturatedFat = item.nutrition.saturatedFat
    }

    func item() throws -> SavedMeal.Item {
        var food: FoodReference?
        if let foodSource, let foodIdentifier {
            guard let source = FoodSource(rawValue: foodSource) else {
                throw CorruptRowError(table: Self.databaseTableName, id: id)
            }
            food = FoodReference(source: source, identifier: foodIdentifier)
        }
        var portion: Portion?
        if let portionKind, let portionAmount {
            let measure = portionMeasureName.flatMap { name in
                portionMeasureGrams.map { Measure(name: name, grams: $0) }
            }
            guard let stored = PortionColumns(kind: portionKind, amount: portionAmount, measure: measure).portion else {
                throw CorruptRowError(table: Self.databaseTableName, id: id)
            }
            portion = stored
        }
        return SavedMeal.Item(
            id: id,
            food: food,
            name: name,
            portion: portion,
            nutrition: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            )
        )
    }
}
