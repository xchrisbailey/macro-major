#if DEBUG
import Foundation
import MacroMajorKit

extension BrandedFoodsIndex {
    /// Where a development copy of the index can be copied in, so Debug builds search Branded
    /// foods without the asset pack, as on the Simulator (see docs/branded-foods-index.md):
    /// Application Support/FoodData/BrandedFoods.sqlite.
    nonisolated static var developmentCopyURL: URL {
        URL.applicationSupportDirectory.appending(path: "FoodData").appending(path: fileName)
    }

    /// The development copy's location when one has been copied in. Used only when the
    /// asset pack isn't on the phone.
    nonisolated static var developmentCopyIfPresent: URL? {
        let url = developmentCopyURL
        return FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) ? url : nil
    }
}
#endif
