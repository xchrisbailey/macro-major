import FoodDatabaseBuilder
import Foundation

// Builds Macro Major's read-only food databases from USDA FoodData Central CSV downloads.
// See scripts/build-generic-foods.sh and scripts/build-branded-foods.sh for the download step.

let usage = """
    Usage:
      build-food-databases generic --foundation <dir> --sr-legacy <dir> --fndds <dir>
          --measure-sources <file.csv> --aliases <file.csv> --output <file.sqlite>
      build-food-databases branded --release <dir> --output <file.sqlite>

    <dir> is an unzipped USDA FoodData Central CSV release (the folder holding food.csv).
    """

func value(of option: String, in arguments: [String]) -> URL? {
    guard let index = arguments.firstIndex(of: option), arguments.indices.contains(index + 1) else { return nil }
    return URL(filePath: arguments[index + 1])
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func size(of url: URL) -> String {
    let bytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
    return Int64(bytes).formatted(.byteCount(style: .file))
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard let output = value(of: "--output", in: arguments) else { fail(usage) }

do {
    switch arguments.first {
    case "generic":
        guard let foundation = value(of: "--foundation", in: arguments),
              let srLegacy = value(of: "--sr-legacy", in: arguments),
              let fndds = value(of: "--fndds", in: arguments),
              let measureSources = value(of: "--measure-sources", in: arguments),
              let aliases = value(of: "--aliases", in: arguments)
        else { fail(usage) }
        let report = try GenericFoodsBuilder(
            foundation: foundation, srLegacy: srLegacy, fndds: fndds,
            foundationMeasureSources: measureSources, searchAliases: aliases
        ).build(to: output)
        print("""
            Wrote \(output.path(percentEncoded: false))
              foods: \(report.foods), measures: \(report.measures)
              foods with Measures of a same-named Food: \(report.foodsWithBorrowedMeasures)
              Foundation foods with Measures from the sources file: \(report.foodsWithMappedMeasures) (unused rows: \(report.unusedMeasureSources))
              Foundation foods still without Measures: \(report.foundationFoodsWithoutMeasures)
              dropped incomplete: \(report.droppedIncomplete), dropped duplicates: \(report.droppedDuplicates)
              size: \(size(of: output))
            """)
    case "branded":
        guard let release = value(of: "--release", in: arguments) else { fail(usage) }
        let report = try BrandedFoodsBuilder(release: release).build(to: output)
        print("""
            Wrote \(output.path(percentEncoded: false))
              foods: \(report.foods), barcodes: \(report.barcodes)
              collapsed package sizes: \(report.collapsedPackageSizes)
              dropped older records: \(report.droppedOlderRecords), discontinued: \(report.droppedDiscontinued)
              dropped incomplete: \(report.droppedIncomplete), invalid barcodes: \(report.droppedInvalidBarcodes)
              size: \(size(of: output))
            """)
    default:
        fail(usage)
    }
} catch {
    fail("Build failed: \(error)")
}
