import Foundation
import GRDB

/// One of a stored Food's Measures, in the order the user listed them.
struct StoredFoodMeasureRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "storedFoodMeasure"
    /// Lowercase text, so ids read the same in SQL, sync and debugging as `UUID.uuidString`.
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var storedFoodId: UUID
    var position: Int
    var name: String
    var grams: Double
}
