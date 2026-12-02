import Foundation
import MacroMajorKit
import OSLog

extension BrandedFoodsIndex {
    /// Where a development copy of the index is copied in, until it arrives as an asset pack
    /// (see docs/branded-foods-index.md): Application Support/FoodData/BrandedFoods.sqlite.
    static var developmentCopyURL: URL {
        URL.applicationSupportDirectory.appending(path: "FoodData").appending(path: fileName)
    }

    /// The development copy of the index, or `nil` when there isn't one; search then skips
    /// Branded foods and barcode lookups start with Custom foods.
    static func developmentCopy() -> BrandedFoodsIndex? {
        let url = developmentCopyURL
        guard FileManager.default.fileExists(atPath: url.path) else {
            Logger.foodData.info("No branded foods index at \(url.path, privacy: .public)")
            return nil
        }
        do {
            return try open(at: url)
        } catch {
            Logger.foodData.error("Can't open the branded foods index: \(error)")
            return nil
        }
    }
}
