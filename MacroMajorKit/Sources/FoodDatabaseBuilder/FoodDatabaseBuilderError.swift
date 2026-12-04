import Foundation
import GRDB
import MacroMajorKit

public enum FoodDatabaseBuilderError: Error, Hashable, CustomStringConvertible {
    /// A CSV the build needs isn't in the download, as in USDA's broken October 2026
    /// Foundation release.
    case missingFile(URL)
    case missingColumn(String, file: URL)
    /// A row doesn't have the header's number of fields, or a quote is never closed (no line).
    case malformedCSV(URL, line: Int?)
    /// A row of the Foundation Measure sources file names a Food the releases don't have under
    /// that id and name, or a source Food without Measures. The mapping was reviewed against
    /// particular releases, so a changed release needs a new review rather than a guess.
    case invalidMeasureSource(URL, line: Int)
    /// A row of the search aliases file names a Food the database doesn't keep under that id
    /// and name.
    case invalidAlias(URL, line: Int)

    public var description: String {
        switch self {
        case .missingFile(let url): "Missing \(url.path(percentEncoded: false))"
        case .missingColumn(let column, let url): "\(url.path(percentEncoded: false)) has no \"\(column)\" column"
        case .malformedCSV(let url, let line):
            "\(url.path(percentEncoded: false)) is malformed at line \(line.map(String.init) ?? "end")"
        case .invalidMeasureSource(let url, let line):
            "\(url.path(percentEncoded: false)) line \(line) doesn't match the USDA releases (unknown or renamed food, or a source without Measures)"
        case .invalidAlias(let url, let line):
            "\(url.path(percentEncoded: false)) line \(line) names a food the database doesn't keep under that id and name"
        }
    }
}
