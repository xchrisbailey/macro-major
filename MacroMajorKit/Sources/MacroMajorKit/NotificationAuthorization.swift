import Foundation

/// Whether the user lets the app post notifications.
public enum NotificationAuthorization: Hashable, Sendable {
    /// Never asked; turning on a reminder asks.
    case notDetermined
    /// Refused, either at the prompt or later in Settings. Only Settings can change it.
    case denied
    case authorized
}
