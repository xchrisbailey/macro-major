import Foundation

/// A retail barcode (EAN-8, UPC-E, UPC-A, EAN-13 or GTIN-14) in one canonical form, so the
/// same product matches whichever way a scanner, a label or a food database wrote it.
///
/// The canonical form is Open Food Facts': leading zeros dropped, then padded back to 8
/// digits for short codes or 13 for the rest. UPC-A `012345678905` (which Vision reports as
/// EAN-13 `0012345678905`) and GTIN-14 `00012345678905` all become `0012345678905`.
public struct Barcode: Hashable, Sendable, CustomStringConvertible {
    /// The canonical digits; what the user database stores and Open Food Facts is asked for.
    public let digits: String

    /// `nil` unless `text` is 8 to 14 digits (surrounding whitespace allowed) and not all zeros.
    public init?(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (8...14).contains(trimmed.count), trimmed.allSatisfy(\.isASCIIDigit) else { return nil }
        let significant = trimmed.drop { $0 == "0" }
        guard !significant.isEmpty else { return nil }
        let length = significant.count <= 8 ? 8 : max(13, significant.count)
        digits = String(repeating: "0", count: length - significant.count) + significant
    }

    public var description: String { digits }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
