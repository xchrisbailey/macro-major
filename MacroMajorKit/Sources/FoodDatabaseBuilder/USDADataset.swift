import Foundation
import GRDB
import MacroMajorKit

/// One unzipped USDA release (Foundation Foods, SR Legacy or FNDDS); all share a layout but
/// differ in how they number nutrients and write portions.
struct USDADataset {
    static let requiredFiles = ["food.csv", "food_nutrient.csv", "food_portion.csv", "measure_unit.csv"]

    enum Kind {
        case foundation, srLegacy, fndds

        /// The `food.data_type` to keep; Foundation downloads also hold thousands of sample and
        /// acquisition rows that aren't Foods.
        var dataType: String {
            switch self {
            case .foundation: "foundation_food"
            case .srLegacy: "sr_legacy_food"
            case .fndds: "survey_fndds_food"
            }
        }
    }

    let directory: URL
    let kind: Kind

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

        /// FNDDS's `food_nutrient.nutrient_id` holds the legacy nutrient number (`nutrient.csv`'s
        /// `nutrient_nbr`), not the id the other releases use.
        static let byNumber = [
            "208": energy, "203": protein, "204": fat, "205": carbsByDifference, "291": fiber,
            "269": totalSugars, "307": sodium, "606": saturatedFat,
        ]
    }

    private static let undeterminedUnit = "9999"
    /// "Reference amount customarily consumed": a labelling term, not a unit anyone measures in.
    private static let referenceAmountUnit = "RACC"

    func read() throws -> [USDAFood] {
        var foods: [Int64: (name: String, publicationDate: String)] = [:]
        try CSVReader.read(file("food.csv"), requiring: ["fdc_id", "data_type", "description", "publication_date"]) { row in
            guard row["data_type"] == kind.dataType, let id = Int64(row["fdc_id"]) else { return }
            let name = row["description"].trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else { return }
            foods[id] = (name, row["publication_date"])
        }

        var amounts: [Int64: [String: Double]] = [:]
        try CSVReader.read(file("food_nutrient.csv"), requiring: ["fdc_id", "nutrient_id", "amount"]) { row in
            let nutrient = kind == .fndds ? Nutrient.byNumber[row["nutrient_id"]] ?? "" : row["nutrient_id"]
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
                  let measure = kind == .fndds ? Self.surveyMeasure(from: row) : Self.measure(from: row, units: units)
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

    /// An FNDDS portion as a Measure of one unit. FNDDS leaves `amount` and the unit empty and
    /// writes the portion out ("1 cup (8 fl oz)", "1/2 bagel"); `modifier` is a portion code.
    /// "Quantity not specified" and "Guideline amount …" are survey defaults, and "1 oz yields"
    /// is the cooked weight of a raw ounce, so none of those are portions to offer.
    private static func surveyMeasure(from row: CSVRow) -> Measure? {
        guard let grams = Double(row["gram_weight"]), grams > 0 else { return nil }
        let description = row["portion_description"].trimmingCharacters(in: .whitespaces)
        guard let space = description.firstIndex(of: " "),
              let amount = quantity(description[..<space]), amount.isFinite, amount > 0
        else { return nil }
        let name = description[description.index(after: space)...].trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty, !name.hasSuffix("yields") else { return nil }
        // "5 oz package" is one package that weighs 5 oz, not five "oz package"s.
        if amount != 1, name.hasPrefix("oz ") || name.hasPrefix("fl oz ") {
            return Measure(name: description, grams: grams)
        }
        return Measure(name: name, grams: grams / amount)
    }

    /// "1", "10", "1.5" or "1/2"; nil for anything else, such as the range in "1-3 ring pretzel".
    private static func quantity(_ text: Substring) -> Double? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false)
        switch parts.count {
        case 1: return Double(parts[0])
        case 2:
            guard let numerator = Double(parts[0]), let denominator = Double(parts[1]), denominator > 0 else { return nil }
            return numerator / denominator
        default: return nil
        }
    }
}
