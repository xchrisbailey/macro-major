import Foundation

/// A Food in any of the databases: its source plus a stable identifier within it
/// (USDA FDC id, barcode or UUID).
public struct FoodReference: Hashable, Sendable {
    public var source: FoodSource
    public var identifier: String

    public init(source: FoodSource, identifier: String) {
        self.source = source
        self.identifier = identifier
    }
}
