import Foundation
import MacroMajorKit

extension WeightHistory {
    /// How far the Trend weight moved in the 7 Days up to `day`, or `nil` without a trend a week back.
    func weekChange(through day: Day, calendar: Calendar) -> Measurement<UnitMass>? {
        guard let now = trendWeight(on: day),
              let weekAgo = trendWeight(on: day.adding(days: -7, calendar: calendar))
        else { return nil }
        return now - weekAgo
    }
}
