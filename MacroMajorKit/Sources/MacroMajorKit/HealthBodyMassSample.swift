import Foundation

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
