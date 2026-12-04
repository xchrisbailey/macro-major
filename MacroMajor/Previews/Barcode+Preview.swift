import MacroMajorKit

extension Barcode {
    /// A barcode of known-good digits, for previews.
    static func preview(_ digits: String) -> Barcode {
        guard let barcode = Barcode(digits) else {
            fatalError("Invalid preview barcode: \(digits)")
        }
        return barcode
    }
}
