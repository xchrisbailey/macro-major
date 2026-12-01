import Foundation

/// One data row of a CSV file, read by column name.
struct CSVRow {
    let fields: [String]
    let columns: [String: Int]

    subscript(column: String) -> String {
        columns[column].map { fields[$0] } ?? ""
    }
}

/// Reads USDA's CSV downloads: a header row, comma-separated, fields optionally double-quoted
/// with `""` for a quote inside one. Descriptions contain commas and quotes, so splitting on
/// commas isn't enough. The file is memory-mapped so the multi-gigabyte branded files don't
/// have to fit in memory.
enum CSVReader {
    static func read(_ url: URL, requiring required: [String], _ body: (CSVRow) throws -> Void) throws {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw FoodDatabaseBuilderError.missingFile(url)
        }
        let data = try Data(contentsOf: url, options: .alwaysMapped)
        var columns: [String: Int]?
        var line = 1
        try parse(data, url: url) { fields in
            defer { line += 1 }
            guard let known = columns else {
                let header = Dictionary(fields.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
                if let missing = required.first(where: { header[$0] == nil }) {
                    throw FoodDatabaseBuilderError.missingColumn(missing, file: url)
                }
                columns = header
                return
            }
            guard fields.count == known.count else {
                throw FoodDatabaseBuilderError.malformedCSV(url, line: line)
            }
            try body(CSVRow(fields: fields, columns: known))
        }
        guard columns != nil else { throw FoodDatabaseBuilderError.malformedCSV(url, line: 1) }
    }

    private static func parse(_ data: Data, url: URL, _ emit: ([String]) throws -> Void) throws {
        let quote = UInt8(ascii: "\""), comma = UInt8(ascii: ","), newline = UInt8(ascii: "\n"), carriageReturn = UInt8(ascii: "\r")
        try data.withUnsafeBytes { raw in
            let bytes = raw.bindMemory(to: UInt8.self)
            var index = bytes.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : 0
            var fields: [String] = []
            var field: [UInt8] = []
            var inQuotes = false
            var rowHasContent = false

            func endField() {
                fields.append(String(decoding: field, as: UTF8.self))
                field.removeAll(keepingCapacity: true)
            }

            while index < bytes.count {
                let byte = bytes[index]
                if inQuotes {
                    if byte == quote {
                        if index + 1 < bytes.count, bytes[index + 1] == quote {
                            field.append(quote)
                            index += 1
                        } else {
                            inQuotes = false
                        }
                    } else {
                        field.append(byte)
                    }
                } else {
                    switch byte {
                    case quote:
                        inQuotes = true
                        rowHasContent = true
                    case comma:
                        endField()
                        rowHasContent = true
                    case carriageReturn:
                        break
                    case newline:
                        if rowHasContent || !field.isEmpty {
                            endField()
                            try emit(fields)
                        }
                        fields.removeAll(keepingCapacity: true)
                        rowHasContent = false
                    default:
                        field.append(byte)
                        rowHasContent = true
                    }
                }
                index += 1
            }
            guard !inQuotes else { throw FoodDatabaseBuilderError.malformedCSV(url, line: nil) }
            if rowHasContent || !field.isEmpty {
                endField()
                try emit(fields)
            }
        }
    }
}
