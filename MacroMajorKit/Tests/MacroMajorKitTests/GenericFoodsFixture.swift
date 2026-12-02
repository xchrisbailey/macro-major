import FoodDatabaseBuilder
import Foundation
import MacroMajorKit

/// Builds Generic foods databases from the small USDA CSV fixtures, through the real builder,
/// into temporary files opened read-only the way the app opens the bundled one.
enum GenericFoodsFixture {
    static var foundation: URL { fixtures.appending(path: "Foundation") }
    static var srLegacy: URL { fixtures.appending(path: "SRLegacy") }
    static var fndds: URL { fixtures.appending(path: "FNDDS") }
    static var measureSources: URL { fixtures.appending(path: "FoundationMeasureSources.csv") }

    private static var fixtures: URL {
        Bundle.module.url(forResource: "USDAFixtures", withExtension: nil)!
    }

    static func temporaryURL() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "generic-foods-\(UUID().uuidString).sqlite")
    }

    /// A copy of the Foundation fixtures where "Bananas, raw" (2000001) has 120 kcal per 100 g.
    static func foundationWithRevisedBanana() throws -> URL {
        let copy = FileManager.default.temporaryDirectory.appending(path: "foundation-\(UUID().uuidString)")
        try FileManager.default.copyItem(at: foundation, to: copy)
        let nutrients = copy.appending(path: "food_nutrient.csv")
        let revised = try String(contentsOf: nutrients, encoding: .utf8)
            .replacing(#""2000001","2048","97.5""#, with: #""2000001","2048","120""#)
        try revised.write(to: nutrients, atomically: true, encoding: .utf8)
        return copy
    }

    static func builder(foundation: URL = foundation, measureSources: URL = measureSources) -> GenericFoodsBuilder {
        GenericFoodsBuilder(foundation: foundation, srLegacy: srLegacy, fndds: fndds, foundationMeasureSources: measureSources)
    }

    /// A Measure sources file with `rows` under the real header.
    static func measureSources(_ rows: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "measure-sources-\(UUID().uuidString).csv")
        try ("foundation_fdc_id,foundation_description,source_fdc_id,source_description\n" + rows)
            .write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    static func build(foundation: URL = foundation) throws -> GenericFoodsDatabase {
        let output = temporaryURL()
        try builder(foundation: foundation).build(to: output)
        return try GenericFoodsDatabase.open(at: output)
    }
}
