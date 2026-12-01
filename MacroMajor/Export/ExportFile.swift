import CoreTransferable
import Foundation
import MacroMajorKit
import UniformTypeIdentifiers

/// One CSV file of the user's data, written only when the share sheet asks for it, so
/// opening Settings never reads the whole log.
nonisolated struct ExportFile: Transferable {
    enum Contents: Sendable {
        case logEntries
        case weighIns
    }

    let contents: Contents
    let logbook: Logbook

    /// The Log entries file, then the Weigh-ins file.
    static func all(from logbook: Logbook) -> [ExportFile] {
        [ExportFile(contents: .logEntries, logbook: logbook), ExportFile(contents: .weighIns, logbook: logbook)]
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { file in
            SentTransferredFile(try file.write())
        }
    }

    var title: String {
        switch contents {
        case .logEntries: String(localized: "Macro Major Log")
        case .weighIns: String(localized: "Macro Major Weigh-ins")
        }
    }

    /// Writes the CSV to a temporary file named for today, replacing an earlier export.
    func write() throws -> URL {
        let csv = switch contents {
        case .logEntries: try logbook.logEntriesCSV()
        case .weighIns: try logbook.weighInsCSV()
        }
        let folder = URL.temporaryDirectory.appending(path: "Export", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "\(title) \(logbook.today).csv", directoryHint: .notDirectory)
        // Excel reads CSV without a byte order mark as the system's legacy encoding, which
        // garbles accented product names.
        try Data("\u{FEFF}\(csv)".utf8).write(to: url, options: .atomic)
        return url
    }
}
