#if DEBUG
import Foundation
import MacroMajorKit
import OSLog

/// Reminder checks without taps:
///
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor -openSettings YES -debugTurnOnReminders YES
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor -openSettings YES -debugNotifications denied
extension DebugLaunchOptions {
    /// Turns both reminders on at launch, which shows the system's permission prompt the
    /// first time.
    nonisolated static var turnsOnReminders: Bool {
        UserDefaults.standard.bool(forKey: "debugTurnOnReminders")
    }

    /// `denied` answers notification permission as refused without the system prompt.
    static var deniesNotifications: Bool {
        UserDefaults.standard.string(forKey: "debugNotifications") == "denied"
    }
}

extension Reminders {
    func applyDebugLaunchOptions() async {
        guard DebugLaunchOptions.turnsOnReminders else { return }
        for kind in ReminderKind.allCases {
            do {
                try await turnOn(kind)
            } catch {
                Logger.reminders.error("Debug reminder launch option failed: \(error)")
            }
        }
    }
}
#endif
