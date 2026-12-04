import Foundation
import GRDB
import MacroMajorKit

/// A product as it will be written: the newest of its package sizes, found by all their barcodes.
struct BrandedProduct {
    var record: BrandedRecord
    var name: String
    var nutrition: Nutrition
    var serving: Measure?
    var barcodes: [Barcode]

    mutating func absorb(_ other: BrandedProduct) {
        let barcodes = barcodes + other.barcodes
        if other.record.isNewer(than: record) { self = other }
        self.barcodes = barcodes
    }
}
