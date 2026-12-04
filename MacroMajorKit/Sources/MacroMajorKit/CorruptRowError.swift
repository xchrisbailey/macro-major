import Foundation
import GRDB

/// Thrown when a stored row can't be read back into the domain, which means the file was
/// changed outside the app.
struct CorruptRowError: Error {
    let table: String
    let id: UUID
}
