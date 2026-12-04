import Foundation

/// Both reminders. Off until the user turns them on.
public struct ReminderSettings: Hashable, Sendable, Codable {
    public var weighIn: Reminder
    public var checkIn: Reminder

    public init(weighIn: Reminder, checkIn: Reminder) {
        self.weighIn = weighIn
        self.checkIn = checkIn
    }

    public static let `default` = ReminderSettings(
        weighIn: Reminder(isOn: false, time: TimeOfDay(hour: 7, minute: 0)),
        checkIn: Reminder(isOn: false, time: TimeOfDay(hour: 9, minute: 0))
    )

    public subscript(kind: ReminderKind) -> Reminder {
        get {
            switch kind {
            case .weighIn: weighIn
            case .checkIn: checkIn
            }
        }
        set {
            switch kind {
            case .weighIn: weighIn = newValue
            case .checkIn: checkIn = newValue
            }
        }
    }
}
