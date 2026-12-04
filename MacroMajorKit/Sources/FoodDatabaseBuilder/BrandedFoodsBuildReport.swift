import Foundation
import GRDB
import MacroMajorKit

/// What a branded build kept and dropped, for the build log.
public struct BrandedFoodsBuildReport: Hashable, Sendable {
    public var foods: Int
    /// Barcodes that find a Food; more than `foods` because package sizes share one.
    public var barcodes: Int
    /// Records replaced by a newer record with the same barcode.
    public var droppedOlderRecords: Int
    /// Products whose newest record says they're no longer sold.
    public var droppedDiscontinued: Int
    /// Records without calories or one of protein, carbs and fat, or with impossible values.
    public var droppedIncomplete: Int
    /// Records whose barcode isn't a retail barcode, so they couldn't be identified.
    public var droppedInvalidBarcodes: Int
    /// Package sizes folded into another size of the same product.
    public var collapsedPackageSizes: Int

    public init(
        foods: Int,
        barcodes: Int,
        droppedOlderRecords: Int,
        droppedDiscontinued: Int,
        droppedIncomplete: Int,
        droppedInvalidBarcodes: Int,
        collapsedPackageSizes: Int
    ) {
        self.foods = foods
        self.barcodes = barcodes
        self.droppedOlderRecords = droppedOlderRecords
        self.droppedDiscontinued = droppedDiscontinued
        self.droppedIncomplete = droppedIncomplete
        self.droppedInvalidBarcodes = droppedInvalidBarcodes
        self.collapsedPackageSizes = collapsedPackageSizes
    }
}
