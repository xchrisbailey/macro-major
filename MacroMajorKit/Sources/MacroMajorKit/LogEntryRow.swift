import Foundation
import GRDB

struct LogEntryRow: Codable, Identifiable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "logEntry"
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var id: UUID
    var day: String
    var meal: String
    var foodSource: String?
    var foodIdentifier: String?
    var portionKind: String?
    var portionAmount: Double?
    var portionMeasureName: String?
    var portionMeasureGrams: Double?
    var name: String?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double?
    var sugar: Double?
    var sodium: Double?
    var saturatedFat: Double?
    var loggedAt: Date

    init(_ entry: LogEntry) {
        id = entry.id
        day = entry.day.description
        meal = entry.meal.rawValue
        foodSource = entry.food?.source.rawValue
        foodIdentifier = entry.food?.identifier
        let portion = entry.portion.map(PortionColumns.init)
        portionKind = portion?.kind
        portionAmount = portion?.amount
        portionMeasureName = portion?.measure?.name
        portionMeasureGrams = portion?.measure?.grams
        name = entry.name
        calories = entry.nutrition.macros.calories
        protein = entry.nutrition.macros.protein
        carbs = entry.nutrition.macros.carbs
        fat = entry.nutrition.macros.fat
        fiber = entry.nutrition.fiber
        sugar = entry.nutrition.sugar
        sodium = entry.nutrition.sodium
        saturatedFat = entry.nutrition.saturatedFat
        loggedAt = entry.loggedAt
    }

    func logEntry() throws -> LogEntry {
        guard let day = Day(iso8601: day), let meal = Meal(rawValue: meal) else {
            throw CorruptRowError(table: Self.databaseTableName, id: id)
        }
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
            let columns = PortionColumns(kind: portionKind, amount: portionAmount, measure: measure)
            guard let stored = columns.portion else {
                throw CorruptRowError(table: Self.databaseTableName, id: id)
            }
            portion = stored
        }
        return LogEntry(
            id: id,
            day: day,
            meal: meal,
            food: food,
            portion: portion,
            name: name,
            nutrition: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            ),
            loggedAt: loggedAt
        )
    }
}
