import MacroMajorKit

/// Screens the scan sheet pushes after a lookup.
enum ScanDestination: Hashable {
    /// The product sheet: what was found, per serving and per 100 g, before logging.
    case product(Food, serving: Measure?, barcode: Barcode)
    /// The Portion screen, starting at one serving when there is one.
    case portion(Food, serving: Measure?)
}
