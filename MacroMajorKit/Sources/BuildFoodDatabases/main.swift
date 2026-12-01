import FoodDatabaseBuilder
import Foundation

// Builds Macro Major's read-only food databases from USDA FoodData Central CSV downloads.
// See scripts/build-generic-foods.sh for the download step.

let usage = """
    Usage:
      build-food-databases generic --foundation <dir> --sr-legacy <dir> --output <file.sqlite>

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

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.first == "generic" else { fail(usage) }
guard let foundation = value(of: "--foundation", in: arguments),
      let srLegacy = value(of: "--sr-legacy", in: arguments),
      let output = value(of: "--output", in: arguments)
else { fail(usage) }

do {
    let report = try GenericFoodsBuilder(foundation: foundation, srLegacy: srLegacy).build(to: output)
    let bytes = (try? output.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
    print("""
        Wrote \(output.path)
          foods: \(report.foods), measures: \(report.measures)
          foods with SR Legacy Measures: \(report.foodsWithBorrowedMeasures)
          dropped incomplete: \(report.droppedIncomplete), dropped duplicates: \(report.droppedDuplicates)
          size: \(ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file))
        """)
} catch {
    fail("Build failed: \(error)")
}
