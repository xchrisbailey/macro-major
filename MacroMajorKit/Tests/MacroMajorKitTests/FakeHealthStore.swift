import Foundation
import MacroMajorKit
import Synchronization

/// Stands in for Apple Health: keeps what was written the way HealthKit does (a save with a
/// sync identifier replaces the stored object only when its version is higher) and serves
/// body-mass changes through an anchor.
final class FakeHealthStore: HealthStore {
    struct State {
        var authorizationRequests = 0
        var foods: [String: HealthFood] = [:]
        var foodSaves: [HealthFood] = []
        var foodDeletes: [String] = []
        var bodyMasses: [String: HealthBodyMass] = [:]
        var bodyMassDeletes: [String] = []
        /// Every body-mass sample added or removed, in order; an anchor is a position in it.
        var bodyMassEvents: [BodyMassEvent] = []
        var failsWrites = false
    }

    enum BodyMassEvent {
        case added(HealthBodyMassSample)
        case deleted(UUID)
    }

    struct WriteFailed: Error {}

    private let state = Mutex(State())

    var snapshot: State { state.withLock { $0 } }

    var foods: [HealthFood] { snapshot.foods.values.sorted { $0.date < $1.date } }

    func failWrites(_ fails: Bool) { state.withLock { $0.failsWrites = fails } }

    /// A reading from another app, such as a smart scale's.
    @discardableResult
    func addBodyMassFromAnotherApp(kilograms: Double, at date: Date) -> UUID {
        let sample = HealthBodyMassSample(id: UUID(), date: date, kilograms: kilograms, isFromThisApp: false)
        state.withLock { $0.bodyMassEvents.append(.added(sample)) }
        return sample.id
    }

    func deleteBodyMassFromAnotherApp(id: UUID) {
        state.withLock { $0.bodyMassEvents.append(.deleted(id)) }
    }

    func requestAuthorization() async throws {
        state.withLock { $0.authorizationRequests += 1 }
    }

    func save(_ food: HealthFood) async throws {
        try state.withLock { state in
            guard !state.failsWrites else { throw WriteFailed() }
            state.foodSaves.append(food)
            if let stored = state.foods[food.syncIdentifier], stored.syncVersion >= food.syncVersion { return }
            state.foods[food.syncIdentifier] = food
        }
    }

    func deleteFood(syncIdentifier: String) async throws {
        try state.withLock { state in
            guard !state.failsWrites else { throw WriteFailed() }
            state.foodDeletes.append(syncIdentifier)
            state.foods[syncIdentifier] = nil
        }
    }

    func save(_ bodyMass: HealthBodyMass) async throws {
        try state.withLock { state in
            guard !state.failsWrites else { throw WriteFailed() }
            if let stored = state.bodyMasses[bodyMass.syncIdentifier], stored.syncVersion >= bodyMass.syncVersion { return }
            state.bodyMasses[bodyMass.syncIdentifier] = bodyMass
            // Health hands the app's own samples back too unless the query excludes them.
            let sample = HealthBodyMassSample(id: UUID(), date: bodyMass.date, kilograms: bodyMass.kilograms, isFromThisApp: true)
            state.bodyMassEvents.append(.added(sample))
        }
    }

    func deleteBodyMass(syncIdentifier: String) async throws {
        try state.withLock { state in
            guard !state.failsWrites else { throw WriteFailed() }
            state.bodyMassDeletes.append(syncIdentifier)
            state.bodyMasses[syncIdentifier] = nil
        }
    }

    func bodyMassChanges(after anchor: Data?) async throws -> HealthBodyMassChanges {
        state.withLock { state in
            let start = anchor.flatMap { Int(String(decoding: $0, as: UTF8.self)) } ?? 0
            let events = state.bodyMassEvents[start...]
            var samples: [HealthBodyMassSample] = []
            var deleted: [UUID] = []
            for event in events {
                switch event {
                case .added(let sample): samples.append(sample)
                case .deleted(let id): deleted.append(id)
                }
            }
            return HealthBodyMassChanges(
                samples: samples,
                deletedSampleIDs: deleted,
                anchor: Data(String(state.bodyMassEvents.count).utf8)
            )
        }
    }
}
