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
    /// A row of the Foundation Measure sources file names a Food the releases don't have under
    /// that id and name, or a source Food without Measures. The mapping was reviewed against
    /// particular releases, so a changed release needs a new review rather than a guess.
    case invalidMeasureSource(URL, line: Int)
    /// A row of the search aliases file names a Food the database doesn't keep under that id
    /// and name.
    case invalidAlias(URL, line: Int)

    public var description: String {
        switch self {
        case .missingFile(let url): "Missing \(url.path)"
        case .missingColumn(let column, let url): "\(url.path) has no \"\(column)\" column"
        case .malformedCSV(let url, let line): "\(url.path) is malformed at line \(line.map(String.init) ?? "end")"
        case .invalidMeasureSource(let url, let line):
            "\(url.path) line \(line) doesn't match the USDA releases (unknown or renamed food, or a source without Measures)"
        case .invalidAlias(let url, let line):
            "\(url.path) line \(line) names a food the database doesn't keep under that id and name"
        }
    }
}

/// What a build kept and dropped, for the build log.
public struct GenericFoodsBuildReport: Hashable, Sendable {
    public var foods: Int
    public var measures: Int
    /// Foods without calories or one of protein, carbs and fat. Inventing numbers would be worse.
    public var droppedIncomplete: Int
    /// Older, SR Legacy or FNDDS Foods whose name a kept Food already has.
    public var droppedDuplicates: Int
    /// Foods with no Measures of their own that took the Measures of the same-named Food they
    /// replaced.
    public var foodsWithBorrowedMeasures: Int
    /// Foundation Foods with no Measures that took those of their source Food in the reviewed
    /// Foundation Measure sources file.
    public var foodsWithMappedMeasures: Int
    /// Rows of that file whose Foundation Food already has Measures or isn't kept.
    public var unusedMeasureSources: Int
    /// Kept Foundation Foods still without Measures: no sensible source Food was found for them.
    public var foundationFoodsWithoutMeasures: Int
}

/// Builds the Generic foods database from USDA FoodData Central CSV downloads: Foundation
/// Foods, SR Legacy and FNDDS (foods as eaten), each an unzipped release directory.
///
/// `foundationMeasureSources` is a reviewed CSV (`foundation_fdc_id`, `foundation_description`,
/// `source_fdc_id`, `source_description`) giving Foundation Foods without household portions the
/// Measures of a similar SR Legacy or FNDDS Food. It's curated by hand rather than matched at
/// build time so that builds stay deterministic and every borrowed Measure was looked at.
///
/// `searchAliases` is a reviewed CSV (`fdc_id`, `description`, `alias`) of other names a kept
/// Food is found by, for drinks and dishes USDA doesn't list under the name people use.
public struct GenericFoodsBuilder {
    let foundation: URL
    let srLegacy: URL
    let fndds: URL
    let foundationMeasureSources: URL
    let searchAliases: URL

    public init(foundation: URL, srLegacy: URL, fndds: URL, foundationMeasureSources: URL, searchAliases: URL) {
        self.foundation = foundation
        self.srLegacy = srLegacy
        self.fndds = fndds
        self.foundationMeasureSources = foundationMeasureSources
        self.searchAliases = searchAliases
    }

    private var releases: [USDADataset] {
        [USDADataset(directory: foundation, kind: .foundation),
         USDADataset(directory: srLegacy, kind: .srLegacy),
         USDADataset(directory: fndds, kind: .fndds)]
    }

    /// Writes the database to `output`, replacing any file there.
    @discardableResult
    public func build(to output: URL) throws -> GenericFoodsBuildReport {
        // Check every input up front so a broken release fails before any work.
        for release in releases {
            for file in USDADataset.requiredFiles {
                let url = release.directory.appending(path: file)
                guard FileManager.default.fileExists(atPath: url.path) else {
                    throw FoodDatabaseBuilderError.missingFile(url)
                }
            }
        }

        var report = GenericFoodsBuildReport(
            foods: 0, measures: 0, droppedIncomplete: 0, droppedDuplicates: 0, foodsWithBorrowedMeasures: 0,
            foodsWithMappedMeasures: 0, unusedMeasureSources: 0, foundationFoodsWithoutMeasures: 0
        )
        let srLegacyFoods = try USDADataset(directory: srLegacy, kind: .srLegacy).read()
        let fnddsFoods = try USDADataset(directory: fndds, kind: .fndds).read()
        // Reviewed sources come before same-named borrowing below: they were chosen by hand,
        // and a source may be a Food that's later dropped as a duplicate.
        let foundationFoods = try applyMeasureSources(
            to: USDADataset(directory: foundation, kind: .foundation).read(),
            sources: srLegacyFoods + fnddsFoods,
            report: &report
        )

        var kept: [String: USDAFood] = [:]
        for foods in [foundationFoods, srLegacyFoods, fnddsFoods] {
            // Foundation first: its newer analyses win over SR Legacy Foods of the same name,
            // and SR Legacy's single foods win over FNDDS's survey foods.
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
        let foundationIDs = Set(foundationFoods.map(\.id))
        report.foundationFoodsWithoutMeasures = foods.count { foundationIDs.contains($0.id) && $0.measures.isEmpty }
        let aliases = try readAliases(of: foods)
        try? FileManager.default.removeItem(at: output)
        let writer = try DatabaseQueue(path: output.path)
        try writer.write { db in
            try GenericFoodsSchema.create(in: db)
            for (key, value) in [("foundationRelease", foundation.lastPathComponent),
                                 ("srLegacyRelease", srLegacy.lastPathComponent),
                                 ("fnddsRelease", fndds.lastPathComponent)] {
                try db.execute(sql: "INSERT INTO metadata (key, value) VALUES (?, ?)", arguments: [key, value])
            }
            for food in foods {
                guard let nutrition = food.nutrition else { continue }
                try GenericFoodRow(id: food.id, name: food.name, nutritionPer100Grams: nutrition, aliases: aliases[food.id] ?? [])
                    .insert(db)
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

extension GenericFoodsBuilder {
    /// The search aliases file's aliases by Food id, checked against the kept `foods`.
    private func readAliases(of foods: [USDAFood]) throws -> [Int64: [String]] {
        let names = Dictionary(uniqueKeysWithValues: foods.map { ($0.id, $0.name) })
        var aliases: [Int64: [String]] = [:]
        var line = 1
        try CSVReader.read(searchAliases, requiring: ["fdc_id", "description", "alias"]) { row in
            line += 1
            let alias = row["alias"].trimmingCharacters(in: .whitespaces)
            guard let id = Int64(row["fdc_id"]), names[id] == row["description"], !alias.isEmpty else {
                throw FoodDatabaseBuilderError.invalidAlias(searchAliases, line: line)
            }
            aliases[id, default: []].append(alias)
        }
        return aliases
    }

    /// `foundationFoods` with the Measures their row in the sources file names, for those
    /// without Measures of their own.
    private func applyMeasureSources(
        to foundationFoods: [USDAFood],
        sources: [USDAFood],
        report: inout GenericFoodsBuildReport
    ) throws -> [USDAFood] {
        var foods = foundationFoods
        let index = Dictionary(uniqueKeysWithValues: foods.enumerated().map { ($1.id, $0) })
        let sources = Dictionary(uniqueKeysWithValues: sources.map { ($0.id, $0) })
        let url = foundationMeasureSources
        var line = 1
        try CSVReader.read(url, requiring: [
            "foundation_fdc_id", "foundation_description", "source_fdc_id", "source_description",
        ]) { row in
            line += 1
            // Check both names so a release that renumbers or renames a Food fails the build
            // instead of quietly attaching the wrong Measures.
            guard let foundationID = Int64(row["foundation_fdc_id"]),
                  let position = index[foundationID],
                  foods[position].name == row["foundation_description"],
                  let sourceID = Int64(row["source_fdc_id"]),
                  let source = sources[sourceID],
                  source.name == row["source_description"],
                  !source.measures.isEmpty
            else { throw FoodDatabaseBuilderError.invalidMeasureSource(url, line: line) }

            guard foods[position].nutrition != nil, foods[position].measures.isEmpty else {
                report.unusedMeasureSources += 1
                return
            }
            foods[position] = foods[position].borrowingMeasures(of: source)
            report.foodsWithMappedMeasures += 1
        }
        return foods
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
