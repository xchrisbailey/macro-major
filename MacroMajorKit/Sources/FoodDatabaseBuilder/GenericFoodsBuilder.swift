import Foundation
import GRDB
import MacroMajorKit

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
                guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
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
        let writer = try DatabaseQueue(path: output.path(percentEncoded: false))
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
