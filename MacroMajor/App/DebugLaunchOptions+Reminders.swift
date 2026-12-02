#if DEBUG
import Foundation

/// Reminder checks without taps. The system's permission prompt can't be answered from the
/// command line, so the denied state is shown with a stand-in scheduler:
///
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor -openSettings YES -debugNotifications denied
///
/// Asking for permission during launch (before any window is up) left the simulator's
/// notification state broken, so there's deliberately no option that turns reminders on.
extension DebugLaunchOptions {
    /// `denied` answers notification permission as refused without the system prompt.
    static var deniesNotifications: Bool {
        UserDefaults.standard.string(forKey: "debugNotifications") == "denied"
    }
}
#endif
