import Foundation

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
