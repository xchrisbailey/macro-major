import Foundation
import GRDB

/// The exported Log entry columns, in file order; raw values are the header.
enum LogEntryColumn: String, CaseIterable {
    case day = "Day"
    case meal = "Meal"
    case foodName = "Food name"
    case foodSource = "Food source"
    case foodID = "Food ID"
    case portion = "Portion"
    case grams = "Grams"
    case calories = "Calories (kcal)"
    case protein = "Protein (g)"
    case carbs = "Carbs (g)"
    case fat = "Fat (g)"
    case fiber = "Fiber (g)"
    case sugar = "Sugar (g)"
    case saturatedFat = "Saturated fat (g)"
    case sodium = "Sodium (mg)"
    case loggedAt = "Logged at"

    func value(of entry: LogEntry, timestamp: Date.ISO8601FormatStyle) -> String {
        let nutrition = entry.nutrition
        return switch self {
        case .day: entry.day.description
        case .meal: entry.meal.exportTitle
        case .foodName: entry.name ?? ""
        case .foodSource: entry.food?.source.exportTitle ?? "Quick add"
        case .foodID: entry.food?.identifier ?? ""
        case .portion: entry.portion?.exportText ?? ""
        case .grams: entry.portion.map { CSV.number($0.grams) } ?? ""
        case .calories: CSV.number(nutrition.macros.calories)
        case .protein: CSV.number(nutrition.macros.protein)
        case .carbs: CSV.number(nutrition.macros.carbs)
        case .fat: CSV.number(nutrition.macros.fat)
        case .fiber: nutrition.fiber.map(CSV.number) ?? ""
        case .sugar: nutrition.sugar.map(CSV.number) ?? ""
        case .saturatedFat: nutrition.saturatedFat.map(CSV.number) ?? ""
        case .sodium: nutrition.sodium.map(CSV.number) ?? ""
        case .loggedAt: entry.loggedAt.formatted(timestamp)
        }
    }
}
