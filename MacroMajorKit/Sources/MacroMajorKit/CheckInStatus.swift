import Foundation

/// Where the user stands with Check-ins today.
public enum CheckInStatus: Hashable, Sendable {
    /// Nothing to start from: setup hasn't run and nothing has been logged yet.
    case notStarted
    /// The first Check-in waits 14 days after setup or the first Log entry; it's on this Day.
    case waiting(until: Day)
    /// A Check-in is waiting for an answer: today's, or the latest one missed.
    case due(CheckIn)
    /// The last Check-in has been answered; the next is on `next`.
    case upToDate(last: CheckInRecord, next: Day)
}
