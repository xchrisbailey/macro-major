import Foundation

/// A Check-in the user answered.
public struct CheckInRecord: Hashable, Sendable {
    public let day: Day
    public let decision: CheckInDecision
    /// The Day the user answered, which can be later than ``day`` for a missed Check-in.
    public let answeredOn: Day
    /// The Expenditure the Check-in worked out, or `nil` when it was held.
    public let expenditure: Double?
    /// The Targets it proposed, or `nil` when it was held.
    public let proposedTargets: Targets?

    public init(day: Day, decision: CheckInDecision, answeredOn: Day, expenditure: Double?, proposedTargets: Targets?) {
        self.day = day
        self.decision = decision
        self.answeredOn = answeredOn
        self.expenditure = expenditure
        self.proposedTargets = proposedTargets
    }
}
