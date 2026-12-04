public enum ReminderError: Error, Hashable, Sendable {
    /// The user refused notifications, now or earlier in Settings.
    case notificationsDenied
}
