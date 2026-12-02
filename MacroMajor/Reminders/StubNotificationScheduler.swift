#if DEBUG
import MacroMajorKit
import Synchronization

/// Notifications that never reach the system, answering permission as told. For previews,
/// and for showing the denied state on a simulator, whose permission prompt can't be
/// answered headlessly: `-debugNotifications denied`.
nonisolated final class StubNotificationScheduler: NotificationScheduler {
    private let authorization: Mutex<NotificationAuthorization>
    private let pending = Mutex<Set<String>>([])

    init(authorization: NotificationAuthorization) {
        self.authorization = Mutex(authorization)
    }

    func authorizationStatus() async -> NotificationAuthorization {
        authorization.withLock { $0 }
    }

    func requestAuthorization() async throws -> Bool {
        authorization.withLock { state in
            if state == .notDetermined { state = .authorized }
            return state == .authorized
        }
    }

    func pendingReminderIdentifiers() async -> Set<String> {
        pending.withLock { $0 }
    }

    func schedule(_ reminder: ScheduledReminder) async throws {
        _ = pending.withLock { $0.insert(reminder.identifier) }
    }

    func removeReminders(withIdentifiers identifiers: [String]) async {
        pending.withLock { $0.subtract(identifiers) }
    }
}
#endif
