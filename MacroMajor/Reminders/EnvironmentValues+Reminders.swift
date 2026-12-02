import MacroMajorKit
import SwiftUI

extension EnvironmentValues {
    /// The app's weigh-in and Check-in reminders, or `nil` when the log couldn't be opened.
    @Entry var reminders: Reminders?
}
