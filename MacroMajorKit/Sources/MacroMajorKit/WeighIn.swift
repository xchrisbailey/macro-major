import Foundation

public enum WeighInError: Error, Hashable, Sendable {
    /// A Weigh-in needs a finite weight above zero.
    case invalidWeight
    /// The Weigh-in being edited no longer exists, for example because another window
    /// deleted it.
    case notFound
}

/// One body-weight reading on a Day. Weight is kept in kilograms whatever units the user
/// reads it in.
public struct WeighIn: Identifiable, Hashable, Sendable {
    public let id: UUID
    /// The Day `weighedAt` fell on when the Weigh-in was saved.
    public internal(set) var day: Day
    public var weighedAt: Date
    public var weight: Measurement<UnitMass>

    var isValid: Bool {
        let kilograms = weight.converted(to: .kilograms).value
        return kilograms.isFinite && kilograms > 0
    }
}
