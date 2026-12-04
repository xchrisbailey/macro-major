import Foundation

/// A weight for one Day: the mean of its Weigh-ins, or its Trend weight.
public struct DayWeight: Identifiable, Hashable, Sendable {
    public let day: Day
    public let weight: Measurement<UnitMass>

    public var id: Day { day }
}
