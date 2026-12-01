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
    @State private var isShowingTextLog = false
    @State private var isShowingWeight: Bool
    @State private var loadErrorMessage: String?

    init(logbook: Logbook, genericFoods: GenericFoodsDatabase?) {
        self.logbook = logbook
        self.genericFoods = genericFoods
        _day = State(initialValue: logbook.today)
        #if DEBUG
        // Lets simulator checks open straight to Weight: `simctl launch <udid> <bundle id> -openWeight YES`.
        _isShowingWeight = State(initialValue: UserDefaults.standard.bool(forKey: "openWeight"))
        #else
        _isShowingWeight = State(initialValue: false)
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
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Targets", systemImage: "target", action: editTargets)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Weight", systemImage: "scalemass", action: showWeight)
                }
                // Hidden, not disabled, when the on-device model isn't ready: no dead ends.
                if TextLogAvailability.isAvailable {
                    ToolbarItem(placement: .bottomBar) {
                        Button("Text Log", systemImage: "text.bubble", action: showTextLog)
                    }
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
            .sheet(isPresented: $isShowingTextLog) {
                TextLogSheet(
                    textLog: .onDevice(search: FoodSearch(logbook: logbook, genericFoods: genericFoods)),
                    logbook: logbook,
                    day: day,
                    meal: .suggested(at: .now, calendar: logbook.calendar)
                )
            }
            .sheet(isPresented: $isEditingTargets) {
                TargetsForm(logbook: logbook, day: day, current: summary?.targets)
            }
            .alert("Can't load today", item: $loadErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .task(id: day) { await observeSummary() }
            #if DEBUG
            .onAppear {
                addFoodMeal = DebugLaunchOptions.addFoodMeal
                TextLogAvailability.logAvailability()
            }
            .task { await openDebugTextLog() }
            #endif
            .task { await followMidnight() }
        }
    }

    private func editTargets() {
        isEditingTargets = true
    }

    private func showTextLog() {
        isShowingTextLog = true
    }

    #if DEBUG
    private func openDebugTextLog() async {
        guard DebugLaunchOptions.textLogSentence != nil else { return }
        // A resizable-window session can only start while no sheet is up.
        try? await Task.sleep(for: .seconds(DebugLaunchOptions.textLogDelay))
        isShowingTextLog = true
    }
    #endif

    private func showWeight() {
        isShowingWeight = true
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
    TodayView(logbook: .preview(), genericFoods: .bundled())
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    TodayView(logbook: .preview(), genericFoods: .bundled())
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}

#Preview("No Targets") {
    TodayView(logbook: .preview(withTargets: false, withEntries: false), genericFoods: .bundled())
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}
