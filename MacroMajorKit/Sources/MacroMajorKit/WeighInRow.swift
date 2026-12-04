import Foundation
import GRDB

struct WeighInRow: Codable, FetchableRecord, PersistableRecord, Identifiable {
    static let databaseTableName = "weighIn"
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var id: UUID
    var day: String
    var weighedAt: Date
    var kilograms: Double

    init(_ weighIn: WeighIn) {
        id = weighIn.id
        day = weighIn.day.description
        weighedAt = weighIn.weighedAt
        kilograms = weighIn.weight.converted(to: .kilograms).value
    }

    func weighIn() throws -> WeighIn {
        guard let day = Day(iso8601: day) else {
            throw CorruptRowError(table: Self.databaseTableName, id: id)
        }
        return WeighIn(id: id, day: day, weighedAt: weighedAt, weight: Measurement(value: kilograms, unit: .kilograms))
    }

    /// Weigh-ins live in their own migration so the table can be added without touching
    /// the Log entry schema.
    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("weighIns") { db in
            try db.create(table: databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("day", .text).notNull().indexed()
                t.column("weighedAt", .datetime).notNull()
                t.column("kilograms", .double).notNull()
            }
        }
    }
}
