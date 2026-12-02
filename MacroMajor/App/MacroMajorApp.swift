import Bedrock
import MacroMajorKit
import SwiftUI

@main
struct MacroMajorApp: App {
    // Opened once per process and shared by every window, so all of them observe the same file.
    @State private var logbook: Result<Logbook, any Error>
    @State private var health: HealthConnection?
    @State private var reminders: Reminders?
    @State private var genericFoods = GenericFoodsDatabase.bundled()
    @State private var brandedFoods = BrandedFoodsIndex.developmentCopy()

    init() {
        let logbook = Result { try Logbook(database: .openDefault()) }
        _logbook = State(initialValue: logbook)
        _health = State(initialValue: (try? logbook.get()).flatMap(HealthConnection.init))
        _reminders = State(initialValue: (try? logbook.get()).map { Reminders(logbook: $0, notifications: Self.notificationScheduler) })
    }

    private static var notificationScheduler: any NotificationScheduler {
        #if DEBUG
        if DebugLaunchOptions.deniesNotifications {
            return StubNotificationScheduler(authorization: .denied)
        }
        #endif
        return UserNotificationScheduler()
    }

    var body: some Scene {
        WindowGroup {
            RootView(logbook: logbook, genericFoods: genericFoods, brandedFoods: brandedFoods)
                .environment(\.health, health)
                .environment(\.reminders, reminders)
                .tint(Colors.primary)
                .bedrockFontSet(.katagami)
        }
    }
}
