import Foundation
import HealthKit
import MacroMajorKit

/// Apple Health through HealthKit: the app's side of `HealthStore`.
///
/// Each nutrient sample inside a food correlation gets its own sync identifier
/// (`<Log entry id>.<nutrient>`) and the entry's version, so a re-save replaces the
/// samples as well as the correlation without relying on HealthKit to cascade.
nonisolated final class HealthKitStore: HealthStore {
    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private let store = HKHealthStore()

    func requestAuthorization() async throws {
        let bodyMass = HKQuantityType(.bodyMass)
        let share = Set(HealthNutrient.allCases.map(\.type) + [bodyMass])
        try await store.requestAuthorization(toShare: share, read: [bodyMass])
    }

    /// Whether the user turned off writing in Health's settings. Health only reveals this
    /// for writing; whether reading is allowed is never said. The status check is a
    /// synchronous call to the Health daemon, so it runs off the main actor.
    @concurrent
    func isWritingDenied() async -> Bool {
        store.authorizationStatus(for: HKQuantityType(.dietaryEnergyConsumed)) == .sharingDenied
    }

    func save(_ food: HealthFood) async throws {
        let samples = HealthNutrient.allCases.compactMap { nutrient -> HKQuantitySample? in
            guard let value = nutrient.value(in: food.nutrition) else { return nil }
            return HKQuantitySample(
                type: nutrient.type,
                quantity: HKQuantity(unit: nutrient.unit, doubleValue: value),
                start: food.date,
                end: food.date,
                metadata: metadata(
                    syncIdentifier: nutrient.syncIdentifier(for: food.syncIdentifier),
                    version: food.syncVersion,
                    foodName: food.name
                )
            )
        }
        let correlation = HKCorrelation(
            type: HKCorrelationType(.food),
            start: food.date,
            end: food.date,
            objects: Set(samples),
            metadata: metadata(syncIdentifier: food.syncIdentifier, version: food.syncVersion, foodName: food.name)
        )
        try await store.save(correlation)
    }

    func deleteFood(syncIdentifier: String) async throws {
        // Deleting the correlation doesn't reliably delete the samples inside it, so both go.
        for nutrient in HealthNutrient.allCases {
            try await delete(nutrient.type, syncIdentifier: nutrient.syncIdentifier(for: syncIdentifier))
        }
        try await delete(HKCorrelationType(.food), syncIdentifier: syncIdentifier)
    }

    func save(_ bodyMass: HealthBodyMass) async throws {
        let sample = HKQuantitySample(
            type: HKQuantityType(.bodyMass),
            quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: bodyMass.kilograms),
            start: bodyMass.date,
            end: bodyMass.date,
            metadata: metadata(syncIdentifier: bodyMass.syncIdentifier, version: bodyMass.syncVersion, foodName: nil)
        )
        try await store.save(sample)
    }

    func deleteBodyMass(syncIdentifier: String) async throws {
        try await delete(HKQuantityType(.bodyMass), syncIdentifier: syncIdentifier)
    }

    func bodyMassChanges(after anchor: Data?) async throws -> HealthBodyMassChanges {
        let thisApp = HKSource.default()
        let notThisApp = NSCompoundPredicate(notPredicateWithSubpredicate: HKQuery.predicateForObjects(from: thisApp))
        let query = HKAnchoredObjectQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.bodyMass), predicate: notThisApp)],
            anchor: try anchor.flatMap { try NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: $0) }
        )
        let result = try await query.result(for: store)
        let kilograms = HKUnit.gramUnit(with: .kilo)
        return HealthBodyMassChanges(
            samples: result.addedSamples.map { sample in
                HealthBodyMassSample(
                    id: sample.uuid,
                    date: sample.startDate,
                    kilograms: sample.quantity.doubleValue(for: kilograms),
                    isFromThisApp: sample.sourceRevision.source.bundleIdentifier == thisApp.bundleIdentifier
                )
            },
            deletedSampleIDs: result.deletedObjects.map(\.uuid),
            anchor: try NSKeyedArchiver.archivedData(withRootObject: result.newAnchor, requiringSecureCoding: true)
        )
    }

    private func delete(_ type: HKObjectType, syncIdentifier: String) async throws {
        let predicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: [syncIdentifier])
        do {
            _ = try await store.deleteObjects(of: type, predicate: predicate)
        } catch let error as HKError where error.code == .errorNoData {
            // Already gone, or this nutrient was never written for the entry.
        }
    }

    private func metadata(syncIdentifier: String, version: Int, foodName: String?) -> [String: Any] {
        var metadata: [String: Any] = [
            HKMetadataKeySyncIdentifier: syncIdentifier,
            HKMetadataKeySyncVersion: version,
        ]
        if let foodName {
            metadata[HKMetadataKeyFoodType] = foodName
        }
        return metadata
    }
}
