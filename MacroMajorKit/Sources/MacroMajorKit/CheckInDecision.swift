import Foundation

/// How the user answered a Check-in.
public enum CheckInDecision: String, Hashable, Sendable {
    // Raw values are stored in the user database; never rename them.
    /// The proposed Targets apply from the Day the user accepted.
    case accepted
    /// The Targets stayed as they were.
    case declined
    /// There was too little data; Targets stayed as they were.
    case held
}
