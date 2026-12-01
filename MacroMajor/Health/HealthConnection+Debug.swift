#if DEBUG
import Foundation
import HealthKit
import MacroMajorKit
import OSLog

extension HealthConnection {
    /// Applies the Health launch arguments in `DebugLaunchOptions`, for simulator checks
    /// that can't tap the Settings toggle.
    func applyDebugLaunchOptions() async {
        do {
            if DebugLaunchOptions.turnsOnHealthSync {
                try await sync.turnOn()
                await syncInBackground()
            }
            if let kilograms = DebugLaunchOptions.scaleReadingKilograms {
                try await saveScaleReading(kilograms: kilograms)
            }
        } catch {
            Logger.health.error("Debug Health launch options failed: \(error)")
        }
    }

    /// A body-mass sample with no sync identifier, as a smart scale's app writes one.
    private func saveScaleReading(kilograms: Double) async throws {
        let health = HKHealthStore()
        let bodyMass = HKQuantityType(.bodyMass)
        try await health.requestAuthorization(toShare: [bodyMass], read: [bodyMass])
        let sample = HKQuantitySample(
            type: bodyMass,
            quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kilograms),
            start: .now,
            end: .now
        )
        try await health.save(sample)
        Logger.health.info("Saved a debug scale reading of \(kilograms) kg")
    }
}
#endif
