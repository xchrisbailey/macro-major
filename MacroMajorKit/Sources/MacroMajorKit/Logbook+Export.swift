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
