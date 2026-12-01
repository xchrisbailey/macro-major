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

    func schedule(_ reminder: ScheduledReminder) async throws {
        state.withLock { $0.pending[reminder.identifier] = reminder }
        changes.yield()
    }

    func removeReminders(withIdentifiers identifiers: [String]) async {
        state.withLock { state in
            for identifier in identifiers { state.pending[identifier] = nil }
        }
        changes.yield()
    }
}
