import Foundation

public enum TextLogError: Error, Hashable, Sendable {
    /// An entry still has no Food or no Portion; the user has to fix or drop it first.
    case entryNotReady
}
