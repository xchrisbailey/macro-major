import Foundation

/// The edge between Health sync and Apple Health. The app implements it with HealthKit;
/// tests use a fake. Kept free of HealthKit types so the Kit builds and tests on macOS.
public protocol HealthStore: Sendable {
    /// Asks the user to let the app write food and body mass and read body mass. Health
    /// never says whether reading was allowed; denied reads just return nothing.
    func requestAuthorization() async throws

    /// Writes a Log entry as one food correlation. Saving again with the same sync
    /// identifier and a higher version replaces it.
    func save(_ food: HealthFood) async throws

    /// Removes the food correlation (and its samples) written with this sync identifier.
    func deleteFood(syncIdentifier: String) async throws

    /// Writes a Weigh-in. Saving again with the same sync identifier and a higher version
    /// replaces it.
    func save(_ bodyMass: HealthBodyMass) async throws

    func deleteBodyMass(syncIdentifier: String) async throws

    /// Body-mass samples added and deleted since `anchor` (everything when `nil`), and the
    /// anchor to pass next time.
    func bodyMassChanges(after anchor: Data?) async throws -> HealthBodyMassChanges
}

/// A Log entry as Apple Health stores it: one food correlation holding energy, protein,
/// carbs and fat, plus fiber, sugar and sodium where known.
public struct HealthFood: Hashable, Sendable {
    /// The Log entry's id.
    public var syncIdentifier: String
    /// Goes up with every change to the Log entry, so Health replaces the older copy.
    public var syncVersion: Int
    public var name: String
    /// When it was eaten: a time on the Log entry's Day.
    public var date: Date
    /// The nutrition the Log entry kept (ADR 0003). Sodium is milligrams.
    public var nutrition: Nutrition

    public init(syncIdentifier: String, syncVersion: Int, name: String, date: Date, nutrition: Nutrition) {
        self.syncIdentifier = syncIdentifier
        self.syncVersion = syncVersion
        self.name = name
        self.date = date
        self.nutrition = nutrition
    }
}

/// A Weigh-in entered in the app, as written to Apple Health.
public struct HealthBodyMass: Hashable, Sendable {
    /// The Weigh-in's id.
    public var syncIdentifier: String
    public var syncVersion: Int
    public var date: Date
    public var kilograms: Double

    public init(syncIdentifier: String, syncVersion: Int, date: Date, kilograms: Double) {
        self.syncIdentifier = syncIdentifier
        self.syncVersion = syncVersion
        self.date = date
        self.kilograms = kilograms
    }
}

/// A body-mass sample read from Apple Health.
public struct HealthBodyMassSample: Hashable, Sendable {
    /// Health's id for the sample.
    public var id: UUID
    public var date: Date
    public var kilograms: Double
    /// Written by this app. Such samples are never read back as Weigh-ins.
    public var isFromThisApp: Bool

    public init(id: UUID, date: Date, kilograms: Double, isFromThisApp: Bool) {
        self.id = id
        self.date = date
        self.kilograms = kilograms
        self.isFromThisApp = isFromThisApp
    }
}

public struct HealthBodyMassChanges: Sendable {
    public var samples: [HealthBodyMassSample]
    public var deletedSampleIDs: [UUID]
    /// Opaque; stored and handed back on the next call.
    public var anchor: Data

    public init(samples: [HealthBodyMassSample], deletedSampleIDs: [UUID], anchor: Data) {
        self.samples = samples
        self.deletedSampleIDs = deletedSampleIDs
        self.anchor = anchor
    }
}
