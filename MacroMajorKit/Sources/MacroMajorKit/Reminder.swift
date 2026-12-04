import Foundation

/// One reminder the user can opt in to. Its time is kept while it's off, so turning it
/// back on picks up where the user left it.
public struct Reminder: Hashable, Sendable, Codable {
    public var isOn: Bool
    public var time: TimeOfDay

    public init(isOn: Bool, time: TimeOfDay) {
        self.isOn = isOn
        self.time = time
    }
}
