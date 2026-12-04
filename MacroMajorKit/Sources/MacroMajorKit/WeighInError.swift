import Foundation

public enum WeighInError: Error, Hashable, Sendable {
    /// A Weigh-in needs a finite weight above zero.
    case invalidWeight
    /// The Weigh-in being edited no longer exists, for example because another window
    /// deleted it.
    case notFound
}
