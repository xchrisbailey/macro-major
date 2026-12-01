import MacroMajorKit

/// A barcode nothing knows, to save as a Custom food. `name` is Open Food Facts' name for
/// the product when it had one but no nutrition.
struct UnknownBarcode: Identifiable {
    let barcode: Barcode
    let name: String

    var id: Barcode { barcode }
}
