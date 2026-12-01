import Foundation
import MacroMajorKit
import Testing

/// Trend weight with a smoothing factor of 0.1: each Day with Weigh-ins moves the trend a
/// tenth of the way from yesterday's trend to that Day's weight. Expected values are worked
/// by hand from that rule.
struct TrendWeightTests {
    private let december1 = Day(year: 2026, month: 12, day: 1)

    private func day(_ offset: Int) -> Day {
        december1.adding(days: offset, calendar: testCalendar)
    }

    @Test func trendStartsAtTheFirstDailyWeightAndMovesATenthOfTheWayEachDay() throws {
        let logbook = try Logbook.fixture(now: "2026-12-03T20:00:00-05:00")

        try logbook.logWeighIn(Measurement(value: 80.0, unit: .kilograms), at: date("2026-12-01T07:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 81.0, unit: .kilograms), at: date("2026-12-02T07:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 79.0, unit: .kilograms), at: date("2026-12-03T07:00:00-05:00"))

        let trend = try logbook.weightHistory().trend
        #expect(trend.map(\.day) == [day(0), day(1), day(2)])
        // 80 → 80 + 0.1 × (81 − 80) = 80.1 → 80.1 + 0.1 × (79 − 80.1) = 79.99
        #expect(trend.map(\.weight.value).isApproximately([80.0, 80.1, 79.99]))
    }

    @Test func daysWithoutWeighInsCarryTheTrendForward() throws {
        let logbook = try Logbook.fixture(now: "2026-12-04T20:00:00-05:00")

        try logbook.logWeighIn(Measurement(value: 80.0, unit: .kilograms), at: date("2026-12-01T07:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 82.0, unit: .kilograms), at: date("2026-12-04T07:00:00-05:00"))

        let trend = try logbook.weightHistory().trend
        #expect(trend.map(\.day) == [day(0), day(1), day(2), day(3)])
        // The gap holds at 80, then one Day's pull: 80 + 0.1 × (82 − 80) = 80.2.
        #expect(trend.map(\.weight.value).isApproximately([80.0, 80.0, 80.0, 80.2]))
    }

    @Test func aDayWeighedSeveralTimesMovesTheTrendOnceByItsMean() throws {
        let logbook = try Logbook.fixture(now: "2026-12-02T20:00:00-05:00")

        try logbook.logWeighIn(Measurement(value: 80.0, unit: .kilograms), at: date("2026-12-01T07:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 81.0, unit: .kilograms), at: date("2026-12-02T07:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 83.0, unit: .kilograms), at: date("2026-12-02T19:00:00-05:00"))

        // Mean 82, one pull: 80 + 0.1 × (82 − 80) = 80.2 (two separate pulls would give 80.29).
        #expect(try logbook.weightHistory().trend.map(\.weight.value).isApproximately([80.0, 80.2]))
    }

    @Test func theTrendRunsOnToTodayAfterTheLastWeighIn() throws {
        let logbook = try Logbook.fixture(now: "2026-12-05T09:00:00-05:00")

        try logbook.logWeighIn(Measurement(value: 80.0, unit: .kilograms), at: date("2026-12-01T07:00:00-05:00"))
        try logbook.logWeighIn(Measurement(value: 81.0, unit: .kilograms), at: date("2026-12-02T07:00:00-05:00"))

        let history = try logbook.weightHistory()
        #expect(history.trend.last?.day == day(4))
        #expect(history.trend.last.map { abs($0.weight.value - 80.1) < 0.0001 } == true)
        #expect(history.trendWeight(on: day(4)).map { abs($0.value - 80.1) < 0.0001 } == true)
        #expect(history.trendWeight(on: day(-1)) == nil)
    }

    @Test func withoutWeighInsThereIsNoTrend() throws {
        let logbook = try Logbook.fixture(now: "2026-12-05T09:00:00-05:00")

        let history = try logbook.weightHistory()
        #expect(history.trend.isEmpty)
        #expect(history.trendWeight(on: logbook.today) == nil)
    }
}
