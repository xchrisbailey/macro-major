import Foundation

/// One data row of a CSV file, read by column name.
struct CSVRow {
    let fields: [String]
    let columns: [String: Int]

    subscript(column: String) -> String {
        columns[column].map { fields[$0] } ?? ""
    }
}
