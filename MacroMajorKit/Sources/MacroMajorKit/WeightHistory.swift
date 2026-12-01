import Foundation

/// A weight for one Day: the mean of its Weigh-ins, or its Trend weight.
public struct DayWeight: Identifiable, Hashable, Sendable {
    public let day: Day
    public let weight: Measurement<UnitMass>

    public var id: Day { day }
}

/// Every Weigh-in, oldest first, with the daily weights they make and the Trend weight.
public struct WeightHistory: Hashable, Sendable {
    /// How far each Day's weight pulls the Trend weight from the day before's.
    ///
    /// 0.1 is the classic weight-trend factor (The Hacker's Diet): roughly a 10-day
    /// average, so a single salty meal or a missed bathroom trip moves the trend by a tenth
    /// of the blip, while a real change of 0.5 kg a week still shows within a week or two.
    public static let smoothingFactor = 0.1

    public let weighIns: [WeighIn]
    /// One weight per Day that has Weigh-ins: their mean, so weighing twice counts once.
    public let dailyWeights: [DayWeight]
    /// Trend weight for every Day from the first Weigh-in through today.
    public let trend: [DayWeight]

    init(weighIns: [WeighIn], through today: Day, calendar: Calendar) {
        self.weighIns = weighIns
        dailyWeights = Dictionary(grouping: weighIns, by: \.day)
            .map { day, weighIns in
                let total = weighIns.reduce(0) { $0 + $1.weight.converted(to: .kilograms).value }
                return DayWeight(day: day, weight: Measurement(value: total / Double(weighIns.count), unit: .kilograms))
            }
            .sorted { $0.day < $1.day }
        trend = Self.trend(of: dailyWeights, through: today, calendar: calendar)
    }

    /// The Trend weight on `day`: carried forward past the last Weigh-in, `nil` before the first.
    public func trendWeight(on day: Day) -> Measurement<UnitMass>? {
        trend.last { $0.day <= day }?.weight
    }

    private static func trend(of dailyWeights: [DayWeight], through today: Day, calendar: Calendar) -> [DayWeight] {
        guard let first = dailyWeights.first, let last = dailyWeights.last else { return [] }
        let end = max(last.day, today)
        let byDay = Dictionary(uniqueKeysWithValues: dailyWeights.map { ($0.day, $0.weight.value) })
        var trend: [DayWeight] = []
        var current = first.weight.value
        var day = first.day
        while day <= end {
            if let weight = byDay[day] {
                current += smoothingFactor * (weight - current)
            }
            trend.append(DayWeight(day: day, weight: Measurement(value: current, unit: .kilograms)))
            day = day.adding(days: 1, calendar: calendar)
        }
        return trend
    }
}
