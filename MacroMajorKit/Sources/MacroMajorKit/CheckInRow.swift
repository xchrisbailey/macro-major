import Foundation
import GRDB

/// One answered Check-in, with what it worked out, so past Check-ins can be explained.
struct CheckInRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "checkIn"
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var id: UUID
    var day: String
    var decision: String
    var answeredOn: String
    var recentLoggedDays: Int
    var recentWeighInDays: Int
    // The proposal's numbers; NULL for a held Check-in.
    var previousExpenditure: Double?
    var estimatedExpenditure: Double?
    var expenditure: Double?
    var trendChangeKilograms: Double?
    var calories: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?

    init(id: UUID, checkIn: CheckIn, decision: CheckInDecision, answeredOn: Day) {
        self.id = id
        day = checkIn.day.description
        self.decision = decision.rawValue
        self.answeredOn = answeredOn.description
        recentLoggedDays = checkIn.recentLoggedDays
        recentWeighInDays = checkIn.recentWeighInDays
        if case .proposal(let proposal) = checkIn.outcome {
            previousExpenditure = proposal.previousExpenditure
            estimatedExpenditure = proposal.estimatedExpenditure
            expenditure = proposal.expenditure
            trendChangeKilograms = proposal.trendChange.converted(to: .kilograms).value
            calories = proposal.targets.macros.calories
            protein = proposal.targets.macros.protein
            carbs = proposal.targets.macros.carbs
            fat = proposal.targets.macros.fat
        }
    }

    func record() throws -> CheckInRecord {
        guard let day = Day(iso8601: day),
              let answeredOn = Day(iso8601: answeredOn),
              let decision = CheckInDecision(rawValue: decision)
        else { throw CorruptRowError(table: Self.databaseTableName, id: id) }
        var targets: Targets?
        if let calories, let protein, let carbs, let fat {
            targets = Targets(calories: calories, protein: protein, carbs: carbs, fat: fat)
        }
        return CheckInRecord(day: day, decision: decision, answeredOn: answeredOn, expenditure: expenditure, proposedTargets: targets)
    }

    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("checkIns") { db in
            try db.create(table: databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("day", .text).notNull().unique()
                t.column("decision", .text).notNull()
                t.column("answeredOn", .text).notNull()
                t.column("recentLoggedDays", .integer).notNull()
                t.column("recentWeighInDays", .integer).notNull()
                t.column("previousExpenditure", .double)
                t.column("estimatedExpenditure", .double)
                t.column("expenditure", .double)
                t.column("trendChangeKilograms", .double)
                t.column("calories", .double)
                t.column("protein", .double)
                t.column("carbs", .double)
                t.column("fat", .double)
            }
        }
    }
}
