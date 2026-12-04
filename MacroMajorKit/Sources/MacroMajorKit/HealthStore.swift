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
