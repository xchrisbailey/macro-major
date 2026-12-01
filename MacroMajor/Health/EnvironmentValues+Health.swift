import SwiftUI

extension EnvironmentValues {
    /// The app's Health sync, or `nil` where Health isn't available.
    @Entry var health: HealthConnection?
}
