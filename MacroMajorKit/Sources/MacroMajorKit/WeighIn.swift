import Foundation

/// One body-weight reading on a Day. Weight is kept in kilograms whatever units the user
/// reads it in.
public struct WeighIn: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var day: Day
    public var weighedAt: Date
    public var weight: Measurement<UnitMass>
}
