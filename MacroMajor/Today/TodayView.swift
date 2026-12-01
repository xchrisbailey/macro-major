import Bedrock
import MacroMajorKit
import SwiftUI

/// The one-column Today view: what's left of today's Targets, then the four Meals.
struct TodayView: View {
    let logbook: Logbook
    let genericFoods: GenericFoodsDatabase?

    @State private var day: Day
    @State private var summary: DaySummary?
    @State private var quickAddMeal: Meal?
    @State private var addFoodMeal: Meal?
    @State private var isEditingTargets = false
    @State private var isShowingWeight: Bool
    @State private var isShowingSettings: Bool
    @State private var firstLaunchSetup: SetupDraft?
    /// Set when setup is skipped, so the Targets form opens once the calculator has gone.
    @State private var wantsManualTargets = false
    @State private var loadErrorMessage: String?
    /// Whether the window is wide enough for the dashboard. The log keeps its place in both
    /// layouts, so crossing the threshold keeps the Day, scroll position and any open sheet.
    @State private var isWide = false

    init(logbook: Logbook, genericFoods: GenericFoodsDatabase?, setupUnits: UnitSystem) {
        self.logbook = logbook
        self.genericFoods = genericFoods
        _day = State(initialValue: logbook.today)
        // Read once when the window opens: a new user goes straight into setup.
        let isSetupPending = (try? logbook.isSetupPending()) ?? false
        #if DEBUG
        // Lets simulator checks open straight to Weight: `simctl launch <udid> <bundle id> -openWeight YES`.
        // Settings and setup have their own options in DebugLaunchOptions.
        let opensWeight = UserDefaults.standard.bool(forKey: "openWeight")
        if DebugLaunchOptions.runsSetup {
            let draft = (try? logbook.lastSetupAnswers()).map(SetupDraft.init) ?? SetupDraft(units: setupUnits)
            _firstLaunchSetup = State(initialValue: draft)
        } else if opensWeight || DebugLaunchOptions.opensSettings || DebugLaunchOptions.addFoodMeal != nil {
            // Another screen was asked for; setup would cover it.
            _firstLaunchSetup = State(initialValue: nil)
        } else {
            _firstLaunchSetup = State(initialValue: isSetupPending ? SetupDraft(units: setupUnits) : nil)
        }
        _isShowingWeight = State(initialValue: opensWeight)
        _isShowingSettings = State(initialValue: DebugLaunchOptions.opensSettings)
        #else
        _firstLaunchSetup = State(initialValue: isSetupPending ? SetupDraft(units: setupUnits) : nil)
        _isShowingWeight = State(initialValue: false)
        _isShowingSettings = State(initialValue: false)
        #endif
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    RemainingSummary(summary: summary, onSetTargets: editTargets)
                }
                .listRowBackground(Colors.bgSurface)

                ForEach(Meal.allCases) { meal in
                    MealSection(
                        meal: meal,
                        entries: summary?.entries(in: meal) ?? [],
                        totals: summary?.totals(in: meal) ?? .zero,
                        onAddFood: { addFoodMeal = meal },
                        onQuickAdd: { quickAddMeal = meal }
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .dashboard(isWide: isWide) {
                DashboardPanel(logbook: logbook, day: day, summary: summary)
            }
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Targets", systemImage: "target", action: editTargets)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Weight", systemImage: "scalemass", action: showWeight)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape", action: showSettings)
                }
            }
            .navigationDestination(isPresented: $isShowingWeight) {
                WeightView(logbook: logbook)
            }
            .sheet(item: $addFoodMeal) { meal in
                FoodSearchSheet(
                    search: FoodSearch(logbook: logbook, genericFoods: genericFoods),
                    logbook: logbook,
                    day: day,
                    meal: meal
                )
            }
            .sheet(item: $quickAddMeal) { meal in
                QuickAddForm(logbook: logbook, day: day, meal: meal)
            }
            .sheet(isPresented: $isEditingTargets) {
                TargetsForm(logbook: logbook, day: day, current: summary?.targets)
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView(logbook: logbook)
            }
            .fullScreenCover(item: $firstLaunchSetup, onDismiss: setupDismissed) { draft in
                SetupView(logbook: logbook, draft: draft, onSkip: skipSetup)
            }
            .alert("Can't load today", item: $loadErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .task(id: day) { await observeSummary() }
            #if DEBUG
            .onAppear { addFoodMeal = DebugLaunchOptions.addFoodMeal }
            #endif
            .task { await followMidnight() }
        }
        .onDashboardWidthChange { isWide = $0 }
    }

    private func editTargets() {
        isEditingTargets = true
    }

    private func showWeight() {
        isShowingWeight = true
    }

    private func showSettings() {
        isShowingSettings = true
    }

    private func skipSetup() {
        do {
            try logbook.skipSetup()
            wantsManualTargets = true
            firstLaunchSetup = nil
        } catch {
            loadErrorMessage = error.localizedDescription
        }
    }

    private func setupDismissed() {
        guard wantsManualTargets else { return }
        wantsManualTargets = false
        isEditingTargets = true
    }

    /// Keeps the summary current as Log entries and Targets change, from any window.
    private func observeSummary() async {
        do {
            for try await summary in logbook.summaryUpdates(for: day) {
                self.summary = summary
            }
        } catch is CancellationError {
            // The Day changed or the view went away.
        } catch {
            loadErrorMessage = error.localizedDescription
        }
    }

    /// Moves to the new Day at midnight, or when the clock or time zone changes; the system
    /// delivers this on return from the background if the change happened while suspended.
    private func followMidnight() async {
        let changes = NotificationCenter.default.notifications(named: UIApplication.significantTimeChangeNotification)
        for await _ in changes {
            day = logbook.today
        }
    }
}

#Preview("Light") {
    TodayView(logbook: .preview(), genericFoods: .bundled(), setupUnits: .metric)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    TodayView(logbook: .preview(), genericFoods: .bundled(), setupUnits: .metric)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}

#Preview("No Targets") {
    TodayView(logbook: .preview(withTargets: false, withEntries: false), genericFoods: .bundled(), setupUnits: .metric)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}
