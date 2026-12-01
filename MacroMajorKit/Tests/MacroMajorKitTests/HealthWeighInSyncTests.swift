import Foundation
import MacroMajorKit
import Testing

/// A Logbook with Health sync already on, on 1 December 2026 at noon in New York.
private func syncedLogbook() async throws -> (Logbook, HealthSync, FakeHealthStore) {
    let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
    let store = FakeHealthStore()
    let sync = HealthSync(logbook: logbook, store: store)
    try await sync.turnOn()
    return (logbook, sync, store)
}

struct WritingWeighInsToHealthTests {
    @Test func aWeighInEnteredInTheAppIsWrittenAndItsEditsReplaceIt() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        var weighIn = try logbook.logWeighIn(Measurement(value: 180, unit: .pounds), at: date("2026-12-01T07:00:00-05:00"))
        try await sync.sync()

        let written = try #require(store.snapshot.bodyMasses.values.only)
        #expect(written.syncIdentifier == weighIn.id.uuidString.lowercased())
        #expect(written.syncVersion == 1)
        #expect(written.date == date("2026-12-01T07:00:00-05:00"))
        #expect(abs(written.kilograms - 81.6466) < 0.0001)

        weighIn.weight = Measurement(value: 81, unit: .kilograms)
        try logbook.updateWeighIn(weighIn)
        try await sync.sync()

        let replaced = try #require(store.snapshot.bodyMasses.values.only)
        #expect(replaced.syncVersion == 2)
        #expect(replaced.kilograms == 81)
    }

    @Test func deletingAWeighInRemovesItFromHealth() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let weighIn = try logbook.logWeighIn(Measurement(value: 81, unit: .kilograms), at: date("2026-12-01T07:00:00-05:00"))
        try await sync.sync()

        try logbook.deleteWeighIn(id: weighIn.id)
        try await sync.sync()

        #expect(store.snapshot.bodyMasses.isEmpty)
        #expect(store.snapshot.bodyMassDeletes == [weighIn.id.uuidString.lowercased()])
    }
}

struct ReadingWeighInsFromHealthTests {
    @Test func weighInsFromOtherAppsAreReadIn() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        store.addBodyMassFromAnotherApp(kilograms: 82.2, at: date("2026-11-30T06:45:00-05:00"))
        store.addBodyMassFromAnotherApp(kilograms: 81.9, at: date("2026-12-01T06:50:00-05:00"))

        try await sync.sync()

        let weighIns = try logbook.weightHistory().weighIns
        #expect(weighIns.map(\.weight.value) == [82.2, 81.9])
        #expect(weighIns.map(\.day) == [Day(year: 2026, month: 11, day: 30), Day(year: 2026, month: 12, day: 1)])
    }

    @Test func theAppsOwnWeighInsAreNeverReadBack() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        try logbook.logWeighIn(Measurement(value: 81, unit: .kilograms), at: date("2026-12-01T07:00:00-05:00"))

        try await sync.sync()
        try await sync.sync()

        #expect(try logbook.weightHistory().weighIns.map(\.weight.value) == [81])
    }

    @Test func readingAgainDoesNotDuplicateWeighIns() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        store.addBodyMassFromAnotherApp(kilograms: 82.2, at: date("2026-11-30T06:45:00-05:00"))
        try await sync.sync()

        store.addBodyMassFromAnotherApp(kilograms: 81.9, at: date("2026-12-01T06:50:00-05:00"))
        try await sync.sync()

        #expect(try logbook.weightHistory().weighIns.map(\.weight.value) == [82.2, 81.9])
    }

    @Test func weighInsReadFromHealthAreNotWrittenBackEvenWhenEdited() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        store.addBodyMassFromAnotherApp(kilograms: 82.2, at: date("2026-11-30T06:45:00-05:00"))
        try await sync.sync()

        var imported = try #require(try logbook.weightHistory().weighIns.only)
        imported.weight = Measurement(value: 82, unit: .kilograms)
        try logbook.updateWeighIn(imported)
        try await sync.sync()

        #expect(store.snapshot.bodyMasses.isEmpty)
    }

    @Test func aReadingDeletedInHealthIsRemovedFromTheApp() async throws {
        let (logbook, sync, store) = try await syncedLogbook()
        let sample = store.addBodyMassFromAnotherApp(kilograms: 82.2, at: date("2026-11-30T06:45:00-05:00"))
        store.addBodyMassFromAnotherApp(kilograms: 81.9, at: date("2026-12-01T06:50:00-05:00"))
        try await sync.sync()

        store.deleteBodyMassFromAnotherApp(id: sample)
        try await sync.sync()

        #expect(try logbook.weightHistory().weighIns.map(\.weight.value) == [81.9])
    }

    @Test func aReadingDeletedInTheAppIsNotReadInAgain() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let store = FakeHealthStore()
        store.addBodyMassFromAnotherApp(kilograms: 82.2, at: date("2026-11-30T06:45:00-05:00"))
        let sync = HealthSync(logbook: logbook, store: store)
        try await sync.turnOn()
        try await sync.sync()

        let imported = try #require(try logbook.weightHistory().weighIns.only)
        try logbook.deleteWeighIn(id: imported.id)
        // Turning sync off and on again reads Health from the start.
        try sync.turnOff()
        try await sync.turnOn()
        try await sync.sync()

        #expect(try logbook.weightHistory().weighIns.isEmpty)
    }

    @Test func nothingIsReadWhileSyncIsOff() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:00:00-05:00")
        let store = FakeHealthStore()
        store.addBodyMassFromAnotherApp(kilograms: 82.2, at: date("2026-11-30T06:45:00-05:00"))

        try await HealthSync(logbook: logbook, store: store).sync()

        #expect(try logbook.weightHistory().weighIns.isEmpty)
    }
}
