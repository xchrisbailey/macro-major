import Foundation
import MacroMajorKit
import Testing

struct WeighInTests {
    @Test func aWeighInIsKeptOnTheDayItWasTaken() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T07:30:00-05:00")

        try logbook.logWeighIn(Measurement(value: 82.4, unit: .kilograms), at: date("2026-12-01T07:15:00-05:00"))

        let history = try logbook.weightHistory()
        #expect(history.weighIns.count == 1)
        #expect(history.weighIns.first?.day == Day(year: 2026, month: 12, day: 1))
        #expect(history.weighIns.first?.weight == Measurement(value: 82.4, unit: .kilograms))
    }

    @Test func aWeighInInPoundsIsKeptInKilograms() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T07:30:00-05:00")

        try logbook.logWeighIn(Measurement(value: 180, unit: .pounds), at: date("2026-12-01T07:15:00-05:00"))

        let weight = try #require(try logbook.weightHistory().weighIns.first?.weight)
        #expect(weight.unit == .kilograms)
        #expect(abs(weight.value - 81.6466) < 0.0001)
    }

    @Test func aLateEveningWeighInCountsOnTheUsersLocalDay() throws {
        let logbook = try Logbook.fixture(now: "2026-12-02T08:00:00-05:00")

        // 23:30 in New York is already 04:30 the next day in UTC.
        try logbook.logWeighIn(Measurement(value: 80, unit: .kilograms), at: date("2026-12-01T23:30:00-05:00"))

        #expect(try logbook.weightHistory().dailyWeights.map(\.day) == [Day(year: 2026, month: 12, day: 1)])
    }

    @Test func severalWeighInsOnOneDayAverageIntoThatDaysWeight() throws {
        let logbook = try Logbook.fixture(now: "2026-12-02T20:00:00-05:00")

        try logbook.logWeighIn(Measurement(value: 81.0, unit: .kilograms), at: date("2026-12-01T07:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 80.0, unit: .kilograms), at: date("2026-12-02T07:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 81.2, unit: .kilograms), at: date("2026-12-02T13:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 81.6, unit: .kilograms), at: date("2026-12-02T19:00:00-05:00"))

        let daily = try logbook.weightHistory().dailyWeights
        #expect(daily.map(\.day) == [Day(year: 2026, month: 12, day: 1), Day(year: 2026, month: 12, day: 2)])
        #expect(daily.map(\.weight.value).isApproximately([81.0, 80.933333]))
    }
}

extension [Double] {
    /// Element-wise equality to within `tolerance`, for weights that went through division.
    func isApproximately(_ other: [Double], tolerance: Double = 0.0001) -> Bool {
        count == other.count && zip(self, other).allSatisfy { abs($0 - $1) < tolerance }
    }
}
