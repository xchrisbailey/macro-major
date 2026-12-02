import Bedrock
import MacroMajorKit
import SwiftUI

/// Shows Today, or explains why the user database couldn't be opened.
struct RootView: View {
    let logbook: Result<Logbook, any Error>
    let genericFoods: GenericFoodsDatabase?
    var brandedFoods: BrandedFoodsIndex?
    @Environment(\.locale) private var locale
    @Environment(\.health) private var health
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        switch logbook {
        case .success(let logbook):
            // The units a new user's setup starts in: their earlier choice, or the locale's.
            TodayView(
                logbook: logbook,
                genericFoods: genericFoods,
                brandedFoods: brandedFoods,
                setupUnits: (try? logbook.unitSystem()) ?? UnitSystem(locale: locale)
            )
            .task {
                await health?.sync.writeChangesAsTheyHappen()
            }
            #if DEBUG
            .task {
                await health?.applyDebugLaunchOptions()
            }
            #endif
            .task(id: scenePhase) {
                // Weigh-ins from other apps are read on launch and each return to the app.
                guard scenePhase == .active else { return }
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
}
