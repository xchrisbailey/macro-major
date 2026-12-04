import Foundation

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
