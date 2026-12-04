import Foundation
import GRDB

/// The user's own data: Log entries, Targets and (in later tickets) everything else the
/// user creates. Primary keys are UUIDs stored as lowercase text so iCloud sync can be
/// added without migrating identifiers (ADR 0002).
public struct UserDatabase: Sendable {
    let writer: any DatabaseWriter

    init(writer: any DatabaseWriter) throws {
        self.writer = writer
        try Self.migrator.migrate(writer)
    }

    /// A throwaway database for tests and previews.
    public static func inMemory() throws -> UserDatabase {
        try UserDatabase(writer: DatabaseQueue())
    }

    /// Opens (creating if needed) the database file at `url`.
    public static func open(at url: URL) throws -> UserDatabase {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        return try UserDatabase(writer: DatabasePool(path: url.path))
    }

    /// The app's database in Application Support, which device backups include.
    public static func openDefault() throws -> UserDatabase {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return try open(at: directory.appending(path: "UserDatabase/user.sqlite"))
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        #if DEBUG
        migrator.eraseDatabaseOnSchemaChange = true
        #endif
        migrator.registerMigration("v1") { db in
            try db.create(table: LogEntryRow.databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("day", .text).notNull().indexed()
                t.column("meal", .text).notNull()
                t.column("foodSource", .text)
                t.column("foodIdentifier", .text)
                t.column("name", .text)
                t.column("calories", .double).notNull()
                t.column("protein", .double).notNull()
                t.column("carbs", .double).notNull()
                t.column("fat", .double).notNull()
                t.column("fiber", .double)
                t.column("sugar", .double)
                t.column("sodium", .double)
                t.column("saturatedFat", .double)
                t.column("loggedAt", .datetime).notNull()
            }
            // Targets history: each row applies from its Day until the next row's Day.
            try db.create(table: TargetsRow.databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("effectiveFrom", .text).notNull().unique()
                t.column("calories", .double).notNull()
                t.column("protein", .double).notNull()
                t.column("carbs", .double).notNull()
                t.column("fat", .double).notNull()
            }
        }
        WeighInRow.registerMigration(in: &migrator)
        SettingRow.registerMigration(in: &migrator)
        migrator.registerMigration("logEntryPortion") { db in
            try db.alter(table: LogEntryRow.databaseTableName) { t in
                t.add(column: "portionKind", .text)
                t.add(column: "portionAmount", .double)
            }
        }
        // A Measure has no identity of its own in the food databases, so a Log entry keeps
        // the one it was logged in: its name and the weight of one.
        migrator.registerMigration("logEntryPortionMeasure") { db in
            try db.alter(table: LogEntryRow.databaseTableName) { t in
                t.add(column: "portionMeasureName", .text)
                t.add(column: "portionMeasureGrams", .double)
            }
        }
        StoredFoodRow.registerMigration(in: &migrator)
        SavedMealRow.registerMigration(in: &migrator)
        HealthSyncRow.registerMigration(in: &migrator)
        RecipeRow.registerMigration(in: &migrator)
        DayMarkRow.registerMigration(in: &migrator)
        CheckInRow.registerMigration(in: &migrator)
        RecipeRow.registerCookedWeightMigration(in: &migrator)
        return migrator
    }
}

/// Thrown when a stored row can't be read back into the domain, which means the file was
/// changed outside the app.
struct CorruptRowError: Error {
    let table: String
    let id: UUID
}

struct LogEntryRow: Codable, Identifiable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "logEntry"
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var id: UUID
    var day: String
    var meal: String
    var foodSource: String?
    var foodIdentifier: String?
    var portionKind: String?
    var portionAmount: Double?
    var portionMeasureName: String?
    var portionMeasureGrams: Double?
    var name: String?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double?
    var sugar: Double?
    var sodium: Double?
    var saturatedFat: Double?
    var loggedAt: Date

    init(_ entry: LogEntry) {
        id = entry.id
        day = entry.day.description
        meal = entry.meal.rawValue
        foodSource = entry.food?.source.rawValue
        foodIdentifier = entry.food?.identifier
        let portion = entry.portion.map(PortionColumns.init)
        portionKind = portion?.kind
        portionAmount = portion?.amount
        portionMeasureName = portion?.measure?.name
        portionMeasureGrams = portion?.measure?.grams
        name = entry.name
        calories = entry.nutrition.macros.calories
        protein = entry.nutrition.macros.protein
        carbs = entry.nutrition.macros.carbs
        fat = entry.nutrition.macros.fat
        fiber = entry.nutrition.fiber
        sugar = entry.nutrition.sugar
        sodium = entry.nutrition.sodium
        saturatedFat = entry.nutrition.saturatedFat
        loggedAt = entry.loggedAt
    }

    func logEntry() throws -> LogEntry {
        guard let day = Day(iso8601: day), let meal = Meal(rawValue: meal) else {
            throw CorruptRowError(table: Self.databaseTableName, id: id)
        }
        var food: FoodReference?
        if let foodSource, let foodIdentifier {
            guard let source = FoodSource(rawValue: foodSource) else {
                throw CorruptRowError(table: Self.databaseTableName, id: id)
            }
            food = FoodReference(source: source, identifier: foodIdentifier)
        }
        var portion: Portion?
        if let portionKind, let portionAmount {
            let measure = portionMeasureName.flatMap { name in
                portionMeasureGrams.map { Measure(name: name, grams: $0) }
            }
            let columns = PortionColumns(kind: portionKind, amount: portionAmount, measure: measure)
            guard let stored = columns.portion else {
                throw CorruptRowError(table: Self.databaseTableName, id: id)
            }
            portion = stored
        }
        return LogEntry(
            id: id,
            day: day,
            meal: meal,
            food: food,
            portion: portion,
            name: name,
            nutrition: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            ),
            loggedAt: loggedAt
        )
    }
}

/// How a Portion is stored: a kind, an amount in that kind's unit, and the Measure for a
/// count of one.
struct PortionColumns {
    // Kinds are stored in the user database; never rename them.
    var kind: String
    var amount: Double
    var measure: Measure?

    init(kind: String, amount: Double, measure: Measure?) {
        self.kind = kind
        self.amount = amount
        self.measure = measure
    }

    init(_ portion: Portion) {
        switch portion {
        case .grams(let grams): self.init(kind: "grams", amount: grams, measure: nil)
        case .ounces(let ounces): self.init(kind: "ounces", amount: ounces, measure: nil)
        case .measure(let measure, let count): self.init(kind: "measure", amount: count, measure: measure)
        }
    }

    var portion: Portion? {
        switch (kind, measure) {
        case ("grams", nil): .grams(amount)
        case ("ounces", nil): .ounces(amount)
        case ("measure", let measure?): .measure(measure, count: amount)
        default: nil
        }
    }
}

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
