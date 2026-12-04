import Foundation
import MacroMajorKit
import Synchronization

/// Stands in for the system's notification center: keeps pending reminders by identifier
/// (adding one with an existing identifier replaces it) and answers the permission prompt
/// the way the test says the user would.
final class FakeNotificationScheduler: NotificationScheduler {
    struct State {
        var authorization = NotificationAuthorization.notDetermined
        /// What the user taps when asked.
        var allowsWhenAsked = true
        var authorizationRequests = 0
        var pending: [String: ScheduledReminder] = [:]
        var schedulingError: (any Error)?
    }

    private let state: Mutex<State>
    private let changes: AsyncStream<Void>.Continuation
    /// Yields after every change to the pending reminders.
    let pendingChanges: AsyncStream<Void>

    init(authorization: NotificationAuthorization = .notDetermined, allowsWhenAsked: Bool = true) {
        state = Mutex(State(authorization: authorization, allowsWhenAsked: allowsWhenAsked))
        (pendingChanges, changes) = AsyncStream.makeStream()
    }

    var snapshot: State { state.withLock { $0 } }

    var pending: [ScheduledReminder] {
        snapshot.pending.values.sorted { $0.identifier < $1.identifier }
    }

    /// The user changes the app's notification permission in Settings.
    func setAuthorization(_ authorization: NotificationAuthorization) {
        state.withLock { $0.authorization = authorization }
    }

    func authorizationStatus() async -> NotificationAuthorization {
        state.withLock { $0.authorization }
    }

    func requestAuthorization() async throws -> Bool {
        state.withLock { state in
            state.authorizationRequests += 1
            // The system only asks once; later requests return the earlier answer.
            if state.authorization == .notDetermined {
                state.authorization = state.allowsWhenAsked ? .authorized : .denied
            }
            return state.authorization == .authorized
        }
    }

    func pendingReminderIdentifiers() async -> Set<String> {
        Set(state.withLock { $0.pending.keys })
    }

    /// Every `schedule` call throws `error` from now on, as the system does when it won't
    /// take the app's notifications.
    func failScheduling(with error: any Error) {
        state.withLock { $0.schedulingError = error }
    }

    func schedule(_ reminder: ScheduledReminder) async throws {
        try state.withLock { state in
            if let error = state.schedulingError { throw error }
            state.pending[reminder.identifier] = reminder
        }
        changes.yield()
    }

    func removeReminders(withIdentifiers identifiers: [String]) async {
        state.withLock { state in
            for identifier in identifiers { state.pending[identifier] = nil }
        }
        changes.yield()
    }

    /// Returns once the pending reminders satisfy `condition`; pair with a test time limit.
    func waitUntil(_ condition: (FakeNotificationScheduler) -> Bool) async {
        if condition(self) { return }
        for await _ in pendingChanges where condition(self) { return }
    }
}
