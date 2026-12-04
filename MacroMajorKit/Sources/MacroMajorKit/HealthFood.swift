import Foundation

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
