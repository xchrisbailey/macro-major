import MacroMajorKit
import OSLog

/// Health sync plus the HealthKit store behind it, shared by every window. Absent on
/// devices without Health.
struct HealthConnection: Sendable {
    let sync: HealthSync
    let store: HealthKitStore

    init?(logbook: Logbook) {
        guard HealthKitStore.isAvailable else { return nil }
        let store = HealthKitStore()
        self.store = store
        sync = HealthSync(logbook: logbook, store: store)
    }

    /// Writes what's pending and reads new Weigh-ins. Runs in the background of the app's
    /// lifecycle, so failures are logged rather than shown; Settings reports denied access.
    func syncInBackground() async {
        do {
            try await sync.sync()
        } catch {
            Logger.health.error("Health sync failed: \(error)")
        }
    }
}
