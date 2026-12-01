import Foundation
import GRDB

extension Logbook {
    /// Every Log entry as CSV (RFC 4180), oldest Day first and in Meal order within a Day.
    /// The file opens with lines crediting USDA FoodData Central and Open Food Facts, whose
    /// data the entries can carry (ODbL asks for the notice on anything derived from it).
    public func logEntriesCSV() throws -> String {
        let entries = try database.writer.read { db in
            try LogEntryRow
                .order(Column("day"), Column("loggedAt"), Column.rowID)
                .fetchAll(db)
                .map { try $0.logEntry() }
        }
        let byDayAndMeal = entries.enumerated()
            .sorted { lhs, rhs in
                (lhs.element.day, lhs.element.meal.position, lhs.offset)
                    < (rhs.element.day, rhs.element.meal.position, rhs.offset)
            }
            .map(\.element)
        let timestamp = Date.ISO8601FormatStyle(timeZoneSeparator: .colon, timeZone: calendar.timeZone)

        var csv = CSV()
        for credit in ExportCredit.allCases {
            csv.append([credit.text])
        }
        csv.append(LogEntryColumn.allCases.map(\.rawValue))
        for entry in byDayAndMeal {
            csv.append(LogEntryColumn.allCases.map { $0.value(of: entry, timestamp: timestamp) })
        }
        return csv.text
    }

    /// Every Weigh-in as CSV (RFC 4180) in the order they were taken, in kilograms and pounds.
    public func weighInsCSV() throws -> String {
        let timestamp = Date.ISO8601FormatStyle(timeZoneSeparator: .colon, timeZone: calendar.timeZone)
        var csv = CSV()
        csv.append(["Day", "Weighed at", "Weight (kg)", "Weight (lb)"])
        for weighIn in try weightHistory().weighIns {
            csv.append([
                weighIn.day.description,
                weighIn.weighedAt.formatted(timestamp),
                CSV.number(weighIn.weight.converted(to: .kilograms).value),
                CSV.number(weighIn.weight.converted(to: .pounds).value),
            ])
        }
        return csv.text
    }
}

/// Credits for the third-party food data a Log entry can carry; English, like the column names.
enum ExportCredit: CaseIterable {
    case usda
    case openFoodFacts

    var text: String {
        switch self {
        case .usda:
            "Generic and branded food data: U.S. Department of Agriculture, Agricultural Research Service. FoodData Central. https://fdc.nal.usda.gov (public domain, CC0 1.0)."
        case .openFoodFacts:
            "Contains information from Open Food Facts (https://openfoodfacts.org), which is made available here under the Open Database License (ODbL)."
        }
    }
}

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

extension FoodSource {
    /// The glossary's name for the source, as written in exports.
    var exportTitle: String {
        switch self {
        case .generic: "Generic food"
        case .branded: "Branded food"
        case .openFoodFacts: "Open Food Facts product"
        case .custom: "Custom food"
        case .recipe: "Recipe"
        }
    }
}

extension Meal {
    var position: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    var exportTitle: String {
        switch self {
        case .breakfast: "Breakfast"
        case .lunch: "Lunch"
        case .dinner: "Dinner"
        case .snacks: "Snacks"
        }
    }
}

extension Portion {
    /// "150 g", "2 oz" or "1.5 cup, chopped", in English with a full stop for decimals.
    var exportText: String {
        switch self {
        case .grams(let grams): "\(CSV.number(grams)) g"
        case .ounces(let ounces): "\(CSV.number(ounces)) oz"
        case .measure(let measure, let count): "\(CSV.number(count)) \(measure.name)"
        }
    }
}

/// Builds RFC 4180 text: CRLF line breaks, and fields holding a comma, quote or line break
/// wrapped in quotes with inner quotes doubled.
struct CSV {
    private(set) var text = ""

    mutating func append(_ fields: [String]) {
        text += fields.map(Self.escape).joined(separator: ",") + "\r\n"
    }

    static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) else { return field }
        return "\"" + field.replacing("\"", with: "\"\"") + "\""
    }

    /// Up to two decimals with a full stop and no grouping, whatever the user's locale, so
    /// spreadsheets read the numbers the same everywhere.
    static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
    }
}
