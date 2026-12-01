import Bedrock
import MacroMajorKit
import OSLog
import SwiftUI

/// Shows Today, or explains why the user database couldn't be opened.
struct RootView: View {
    let logbook: Result<Logbook, any Error>
    let genericFoods: GenericFoodsDatabase?
    @Environment(\.locale) private var locale
    @Environment(\.health) private var health
    @Environment(\.reminders) private var reminders
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        switch logbook {
        case .success(let logbook):
            // The units a new user's setup starts in: their earlier choice, or the locale's.
            TodayView(
                logbook: logbook,
                genericFoods: genericFoods,
                setupUnits: (try? logbook.unitSystem()) ?? UnitSystem(locale: locale)
            )
            .task {
                await health?.sync.writeChangesAsTheyHappen()
            }
            .task {
                await reminders?.keepScheduled()
            }
            #if DEBUG
            .task {
                await health?.applyDebugLaunchOptions()
            }
            .task {
                await reminders?.applyDebugLaunchOptions()
            }
            #endif
            .task(id: scenePhase) {
                // Weigh-ins from other apps are read on launch and each return to the app,
                // and Check-in reminders are topped up as Days pass.
                guard scenePhase == .active else { return }
                await rescheduleReminders()
                await health?.syncInBackground()
            }
        case .failure(let error):
            ContentUnavailableView {
                Label("Can't open your log", systemImage: "exclamationmark.triangle")
            } description: {
                Text(error.localizedDescription)
            }
            .background(Colors.bg)
        }
    }

    /// Runs in the background of the app's lifecycle, so failures are logged rather than shown.
    private func rescheduleReminders() async {
        do {
            try await reminders?.reschedule()
        } catch {
            Logger.reminders.error("Rescheduling reminders failed: \(error)")
        }
    }
}
