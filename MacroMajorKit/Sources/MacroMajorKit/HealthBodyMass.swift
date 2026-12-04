import Foundation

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
