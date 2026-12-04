import Foundation
import GRDB

/// What a scanned barcode turned out to be.
public enum BarcodeLookupResult: Hashable, Sendable {
    /// A Branded food, Custom food or Open Food Facts product with the barcode, and the
    /// label's serving when it has one.
    case found(Food, serving: Measure?)
    /// Nothing has the barcode. `productName` is Open Food Facts' name for a product it knows
    /// but has no nutrition for, to start a Custom food from.
    case notFound(productName: String?)
}
