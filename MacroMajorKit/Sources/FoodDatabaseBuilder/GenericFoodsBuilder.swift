import Foundation
import GRDB
import MacroMajorKit

public enum FoodDatabaseBuilderError: Error, Hashable, CustomStringConvertible {
    /// A CSV the build needs isn't in the download, as in USDA's broken October 2026
    /// Foundation release.
    case missingFile(URL)
    case missingColumn(String, file: URL)
    /// A row doesn't have the header's number of fields, or a quote is never closed (no line).
    case malformedCSV(URL, line: Int?)

    public var description: String {
        switch self {
        case .missingFile(let url): "Missing \(url.path)"
        case .missingColumn(let column, let url): "\(url.path) has no \"\(column)\" column"
        case .malformedCSV(let url, let line): "\(url.path) is malformed at line \(line.map(String.init) ?? "end")"
        }
    }
}

/// What a build kept and dropped, for the build log.
public struct GenericFoodsBuildReport: Hashable, Sendable {
    public var foods: Int
    public var measures: Int
    /// Foods without calories or one of protein, carbs and fat. Inventing numbers would be worse.
    public var droppedIncomplete: Int
    /// Older or SR Legacy Foods whose name a kept Food already has.
    public var droppedDuplicates: Int
    /// Foundation Foods with no Measures of their own that took the Measures of the SR Legacy
    /// Food of the same name they replaced.
    public var foodsWithBorrowedMeasures: Int
}

/// Builds the Generic foods database from USDA FoodData Central CSV downloads: Foundation
/// Foods and SR Legacy, each an unzipped release directory.
public struct GenericFoodsBuilder {
    let foundation: URL
    let srLegacy: URL

    public init(foundation: URL, srLegacy: URL) {
        self.foundation = foundation
        self.srLegacy = srLegacy
    }

    /// Writes the database to `output`, replacing any file there.
    @discardableResult
    public func build(to output: URL) throws -> GenericFoodsBuildReport {
        // Check every input up front so a broken release fails before any work.
        for directory in [foundation, srLegacy] {
            for file in USDADataset.requiredFiles {
                let url = directory.appending(path: file)
                guard FileManager.default.fileExists(atPath: url.path) else {
                    throw FoodDatabaseBuilderError.missingFile(url)
                }
            }
        }

        // Foundation first: its newer analyses win over SR Legacy Foods of the same name.
        var report = GenericFoodsBuildReport(
            foods: 0, measures: 0, droppedIncomplete: 0, droppedDuplicates: 0, foodsWithBorrowedMeasures: 0
        )
        var kept: [String: USDAFood] = [:]
        for dataset in [USDADataset(directory: foundation, dataType: "foundation_food"),
                        USDADataset(directory: srLegacy, dataType: "sr_legacy_food")] {
            let foods = try dataset.read()
            report.droppedIncomplete += foods.count { $0.nutrition == nil }
            var newest: [String: USDAFood] = [:]
            for food in foods where food.nutrition != nil {
                let key = SearchText(food.name).normalized
                if let other = newest[key] {
                    report.droppedDuplicates += 1
                    if (food.publicationDate, food.id) > (other.publicationDate, other.id) { newest[key] = food }
                } else {
                    newest[key] = food
                }
            }
            for (key, food) in newest {
                guard let keeper = kept[key] else {
                    kept[key] = food
                    continue
                }
                report.droppedDuplicates += 1
                // Many Foundation Foods were analysed without household portions, so
                // "½ cup blueberries" would have no Measure. The replaced food's portions
                // describe the same food, so carry them across.
                if keeper.measures.isEmpty, !food.measures.isEmpty {
                    kept[key] = keeper.borrowingMeasures(of: food)
                    report.foodsWithBorrowedMeasures += 1
                }
            }
        }

        let foods = kept.values.sorted { $0.id < $1.id }
        try? FileManager.default.removeItem(at: output)
        let writer = try DatabaseQueue(path: output.path)
        try writer.write { db in
            try GenericFoodsSchema.create(in: db)
            for (key, value) in [("foundationRelease", foundation.lastPathComponent),
                                 ("srLegacyRelease", srLegacy.lastPathComponent)] {
                try db.execute(sql: "INSERT INTO metadata (key, value) VALUES (?, ?)", arguments: [key, value])
            }
            for food in foods {
                guard let nutrition = food.nutrition else { continue }
                try GenericFoodRow(id: food.id, name: food.name, nutritionPer100Grams: nutrition).insert(db)
                for (position, measure) in food.measures.enumerated() {
                    try GenericMeasureRow(foodId: food.id, position: position, name: measure.name, grams: measure.grams).insert(db)
                }
            }
            try GenericFoodsSchema.createSearchIndex(in: db)
        }
        // Rollback journal, not WAL, and compacted: the app opens this read-only from the bundle.
        try writer.vacuum()
        try writer.close()

        report.foods = foods.count
        report.measures = foods.reduce(0) { $0 + $1.measures.count }
        return report
    }
}

/// One Food as read from a USDA release, before it's written.
struct USDAFood {
    let id: Int64
    let name: String
    let publicationDate: String
    /// `nil` when calories or one of protein, carbs and fat is missing.
    let nutrition: Nutrition?
    let measures: [Measure]

    func borrowingMeasures(of other: USDAFood) -> USDAFood {
        USDAFood(id: id, name: name, publicationDate: publicationDate, nutrition: nutrition, measures: other.measures)
    }
}

/// One unzipped USDA release (Foundation Foods or SR Legacy); both share a layout.
struct USDADataset {
    static let requiredFiles = ["food.csv", "food_nutrient.csv", "food_portion.csv", "measure_unit.csv"]

    let directory: URL
    /// The `food.data_type` to keep; Foundation downloads also hold thousands of sample and
    /// acquisition rows that aren't Foods.
    let dataType: String

    // USDA nutrient ids. Amounts are per 100 g.
    private enum Nutrient {
        static let energy = "1008"
        static let energyAtwaterSpecific = "2048"
        static let energyAtwaterGeneral = "2047"
        static let protein = "1003"
        static let fat = "1004"
        static let carbsByDifference = "1005"
        static let carbsBySummation = "1050"
        static let fiber = "1079"
        static let fiberAOAC = "2033"
        static let totalSugars = "2000"
        static let sugarsTotal = "1063"
        static let sodium = "1093"
        static let saturatedFat = "1258"

        static let all: Set = [energy, energyAtwaterSpecific, energyAtwaterGeneral, protein, fat,
                               carbsByDifference, carbsBySummation, fiber, fiberAOAC, totalSugars,
                               sugarsTotal, sodium, saturatedFat]
    }

    private static let undeterminedUnit = "9999"
    /// "Reference amount customarily consumed": a labelling term, not a unit anyone measures in.
    private static let referenceAmountUnit = "RACC"

    func read() throws -> [USDAFood] {
        var foods: [Int64: (name: String, publicationDate: String)] = [:]
        try CSVReader.read(file("food.csv"), requiring: ["fdc_id", "data_type", "description", "publication_date"]) { row in
            guard row["data_type"] == dataType, let id = Int64(row["fdc_id"]) else { return }
            let name = row["description"].trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else { return }
            foods[id] = (name, row["publication_date"])
        }

        var amounts: [Int64: [String: Double]] = [:]
        try CSVReader.read(file("food_nutrient.csv"), requiring: ["fdc_id", "nutrient_id", "amount"]) { row in
            let nutrient = row["nutrient_id"]
            guard Nutrient.all.contains(nutrient), let id = Int64(row["fdc_id"]), foods[id] != nil,
                  let amount = Double(row["amount"]), amount.isFinite, amount >= 0
            else { return }
            amounts[id, default: [:]][nutrient] = amount
        }

        var units: [String: String] = [:]
        try CSVReader.read(file("measure_unit.csv"), requiring: ["id", "name"]) { row in
            units[row["id"]] = row["name"]
        }

        var portions: [Int64: [(order: Int, id: Int, measure: Measure)]] = [:]
        try CSVReader.read(file("food_portion.csv"), requiring: [
            "id", "fdc_id", "seq_num", "amount", "measure_unit_id", "portion_description", "modifier", "gram_weight",
        ]) { row in
            guard let id = Int64(row["fdc_id"]), foods[id] != nil,
                  let measure = Self.measure(from: row, units: units)
            else { return }
            portions[id, default: []].append((Int(row["seq_num"]) ?? .max, Int(row["id"]) ?? .max, measure))
        }

        return foods.map { id, food in
            let measures = (portions[id] ?? [])
                .sorted { ($0.order, $0.id) < ($1.order, $1.id) }
                .map(\.measure)
            var seen: Set<String> = []
            return USDAFood(
                id: id,
                name: food.name,
                publicationDate: food.publicationDate,
                nutrition: Self.nutrition(from: amounts[id] ?? [:]),
                measures: measures.filter { seen.insert($0.name.lowercased()).inserted }
            )
        }
    }

    private func file(_ name: String) -> URL {
        directory.appending(path: name)
    }

    /// Foundation Foods mostly reports energy and carbs under newer nutrient ids than SR
    /// Legacy; take the classic one first and fall back so both read the same way.
    private static func nutrition(from amounts: [String: Double]) -> Nutrition? {
        guard let calories = amounts[Nutrient.energy] ?? amounts[Nutrient.energyAtwaterSpecific] ?? amounts[Nutrient.energyAtwaterGeneral],
              let protein = amounts[Nutrient.protein],
              let fat = amounts[Nutrient.fat],
              let carbs = amounts[Nutrient.carbsByDifference] ?? amounts[Nutrient.carbsBySummation]
        else { return nil }
        return Nutrition(
            macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
            fiber: amounts[Nutrient.fiber] ?? amounts[Nutrient.fiberAOAC],
            sugar: amounts[Nutrient.totalSugars] ?? amounts[Nutrient.sugarsTotal],
            sodium: amounts[Nutrient.sodium],
            saturatedFat: amounts[Nutrient.saturatedFat]
        )
    }

    /// A portion row as a Measure of one unit: "2 tablespoon = 33.9 g" becomes
    /// "tablespoon = 16.95 g". SR Legacy keeps the unit in `modifier` with an undetermined
    /// unit id; Foundation uses the unit id and adds detail in `modifier`.
    private static func measure(from row: CSVRow, units: [String: String]) -> Measure? {
        guard let amount = Double(row["amount"]), amount > 0,
              let grams = Double(row["gram_weight"]), grams > 0
        else { return nil }
        let unitID = row["measure_unit_id"]
        let unit = unitID == undeterminedUnit ? nil : units[unitID]
        guard unit != referenceAmountUnit else { return nil }
        let name = [unit, row["modifier"], row["portion_description"]]
            .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        guard !name.isEmpty else { return nil }
        return Measure(name: name, grams: grams / amount)
    }
}
