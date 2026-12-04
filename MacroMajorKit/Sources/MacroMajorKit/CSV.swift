import Foundation
import GRDB

/// Builds RFC 4180 text: CRLF line breaks, and fields holding a comma, quote or line break
/// wrapped in quotes with inner quotes doubled.
struct CSV {
    private(set) var text = ""

    mutating func append(_ fields: [String]) {
        text += fields.map(Self.escape).joined(separator: ",") + "\r\n"
    }

    static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) else { return field }
        return "\"" + field.replacing("\"", with: "\"\"") + "\""
    }

    /// Up to two decimals with a full stop and no grouping, whatever the user's locale, so
    /// spreadsheets read the numbers the same everywhere.
    static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
    }
}
