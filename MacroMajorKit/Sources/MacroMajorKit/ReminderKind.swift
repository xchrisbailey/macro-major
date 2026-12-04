import Foundation

/// What a reminder nudges the user to do.
public enum ReminderKind: String, CaseIterable, Hashable, Sendable {
    /// Each Day at the chosen time, unless that Day already has a Weigh-in.
    case weighIn
    /// On the Check-in weekday, at the chosen time, when a Check-in is due that Day.
    case checkIn
}
