import Foundation
import GRDB

struct TargetsRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "targets"
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var id: UUID
    var effectiveFrom: String
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double

    init(id: UUID, effectiveFrom: Day, targets: Targets) {
        self.id = id
        self.effectiveFrom = effectiveFrom.description
        calories = targets.macros.calories
        protein = targets.macros.protein
        carbs = targets.macros.carbs
        fat = targets.macros.fat
    }

    var targets: Targets {
        Targets(calories: calories, protein: protein, carbs: carbs, fat: fat)
    }
}
