import Bedrock
import MacroMajorKit
import SwiftUI

/// The one-column log view: what's left of the chosen Day's Targets, then its four Meals.
/// Opens on today; the bottom bar moves between Days.
struct TodayView: View {
    let logbook: Logbook
    let genericFoods: GenericFoodsDatabase?
    let brandedFoods: BrandedFoodsState
    @Environment(\.locale) private var locale

    @State private var today: Day
    @State private var day: Day
    @State private var summary: DaySummary?
    @State private var quickAddMeal: Meal?
    @State private var addFoodMeal: Meal?
    @State private var editingEntry: LogEntry?
    @State private var copySource: CopySource?
    @State private var savedMealDraft: SavedMealDraft?
    @State private var isShowingSavedMeals = false
    @State private var isEditingTargets = false
    @State private var isShowingTextLog = false
    @State private var isShowingWeight: Bool
    @State private var loggedAgainCount = 0
    @State private var isShowingSettings: Bool
    @State private var firstLaunchSetup: SetupDraft?
    /// Set when setup is skipped, so the Targets form opens once the calculator has gone.
    @State private var wantsManualTargets = false
    @State private var loadErrorMessage: String?
    @State private var changeErrorMessage: String?
    /// Whether the window is wide enough for the dashboard. The log keeps its place in both
    /// layouts, so crossing the threshold keeps the Day, scroll position and any open sheet.
    @State private var isWide = false
    /// A due Check-in offered on launch, including one missed while the app was closed.
    @State private var launchCheckIn: CheckIn?

    init(logbook: Logbook, genericFoods: GenericFoodsDatabase?, brandedFoods: BrandedFoodsState = .notDownloaded) {
        self.logbook = logbook
        self.genericFoods = genericFoods
        self.brandedFoods = brandedFoods
        let today = logbook.today
        _today = State(initialValue: today)
        #if DEBUG
        _day = State(initialValue: today.adding(days: -DebugLaunchOptions.daysAgo, calendar: logbook.calendar))
        // Lets simulator checks open straight to Weight: `simctl launch <udid> <bundle id> -openWeight YES`.
        // Settings and setup have their own options in DebugLaunchOptions.
        _isShowingWeight = State(initialValue: UserDefaults.standard.bool(forKey: "openWeight"))
        _isShowingSettings = State(initialValue: DebugLaunchOptions.opensSettings && DebugLaunchOptions.settingsDelay == 0)
        #else
        _day = State(initialValue: today)
        _isShowingWeight = State(initialValue: false)
        _isShowingSettings = State(initialValue: false)
        #endif
    }

    private var search: FoodSearch {
        FoodSearch(logbook: logbook, genericFoods: genericFoods, brandedFoods: brandedFoods)
    }

    private var logAgainTitle: LocalizedStringResource {
        day == today ? "Log again" : "Log again today"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    RemainingSummary(summary: summary, isToday: day == today, onSetTargets: editTargets)
                    if let summary, DayMarkNote.applies(to: summary) {
                        DayMarkNote(summary: summary)
                    }
                }
                .listRowBackground(Colors.bgSurface)

                ForEach(Meal.allCases) { meal in
                    MealSection(
                        meal: meal,
                        entries: summary?.entries(in: meal) ?? [],
                        totals: summary?.totals(in: meal) ?? .zero,
                        logAgainTitle: logAgainTitle,
                        onAddFood: { addFoodMeal = meal },
                        onQuickAdd: { quickAddMeal = meal },
                        onEdit: { editingEntry = $0 },
                        onLogAgain: logAgain,
                        onDelete: delete,
                        onCopy: { copySource = .meal(meal, day) },
                        onSave: { saveAsSavedMeal(meal) }
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .dashboard(isWide: isWide) {
                DashboardPanel(logbook: logbook, day: day, summary: summary)
            }
            .navigationTitle(day.title(relativeTo: today, calendar: logbook.calendar))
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
                ToolbarItem(placement: .secondaryAction) {
                    Button("Copy Day to another Day", systemImage: "doc.on.doc", action: copyDay)
                        .disabled(summary?.isEmpty ?? true)
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button("Saved meals", systemImage: "fork.knife", action: showSavedMeals)
                }
                ToolbarItem(placement: .secondaryAction) {
                    DayMarkButton(summary: summary, onMark: markDay)
                }
                DayNavigationToolbar(day: $day, today: today, calendar: logbook.calendar)
                // Hidden, not disabled, when the on-device model isn't ready: no dead ends.
                if TextLogAvailability.isAvailable {
                    // Day navigation adds its own flexible spacer before Today when it shows it.
                    ToolbarSpacer(day == today ? .flexible : .fixed, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) {
                        Button("Text Log", systemImage: "text.bubble", action: showTextLog)
                    }
                }
            }
            .navigationDestination(isPresented: $isShowingWeight) {
                WeightView(logbook: logbook)
            }
            .navigationDestination(isPresented: $isShowingSavedMeals) {
                SavedMealsView(logbook: logbook, search: search)
            }
            .sheet(item: $addFoodMeal) { meal in
                FoodSearchSheet(search: search, logbook: logbook, day: day, meal: meal)
            }
            .sheet(item: $quickAddMeal) { meal in
                QuickAddForm(logbook: logbook, day: day, meal: meal)
            }
            .sheet(item: $editingEntry) { entry in
                EditLogEntryForm(entry: entry, logbook: logbook, search: search)
            }
            .sheet(item: $copySource) { source in
                CopyToDayForm(logbook: logbook, source: source, entryCount: entryCount(of: source), onCopied: show)
            }
            .sheet(item: $savedMealDraft) { draft in
                SavedMealEditor(logbook: logbook, search: search, draft: draft)
            }
            .sheet(isPresented: $isShowingTextLog) {
                TextLogSheet(
                    textLog: .onDevice(search: search),
                    logbook: logbook,
                    day: day,
                    meal: .suggested(at: .now, calendar: logbook.calendar)
                )
            }
            .sheet(isPresented: $isEditingTargets) {
                TargetsForm(logbook: logbook, day: day, current: summary?.targets)
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView(logbook: logbook)
            }
            .sheet(item: $launchCheckIn) { checkIn in
                CheckInSheet(logbook: logbook, checkIn: checkIn)
            }
            .fullScreenCover(item: $firstLaunchSetup, onDismiss: setupDismissed) { draft in
                SetupView(logbook: logbook, draft: draft, onSkip: skipSetup)
            }
            .alert("Can't load this Day", item: $loadErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .alert("Can't change the log", item: $changeErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .sensoryFeedback(.success, trigger: loggedAgainCount)
            .task(id: day) { await observeSummary() }
            #if DEBUG
            .onAppear(perform: applyDebugLaunchOptions)
            .task { await openDebugTextLog() }
            .task { await openDebugSettingsLater() }
            #endif
            .task { await followMidnight() }
            .task { await prepareLaunch() }
        }
        .onDashboardWidthChange { isWide = $0 }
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

    private func copyDay() {
        copySource = .day(day)
    }

    private func showSavedMeals() {
        isShowingSavedMeals = true
    }

    /// Opens a new Saved meal holding the Meal's Log entries, to name and adjust before saving.
    private func saveAsSavedMeal(_ meal: Meal) {
        savedMealDraft = .from(summary?.entries(in: meal) ?? [])
    }

    private func show(_ day: Day) {
        self.day = day
    }

    private func entryCount(of source: CopySource) -> Int {
        switch source {
        case .meal(let meal, _): summary?.entries(in: meal).count ?? 0
        case .day: summary?.entryCount ?? 0
        }
    }

    /// Logs the entry again into the same Meal today, using the Food as it is now when it
    /// can still be found (ADR 0003 keeps the old entry as it was).
    private func logAgain(_ entry: LogEntry) {
        Task {
            do {
                let food = try await search.currentFood(for: entry)
                try logbook.logAgain(entry, as: food, to: entry.meal, on: logbook.today)
                loggedAgainCount += 1
            } catch {
                changeErrorMessage = error.localizedDescription
            }
        }
    }

    private func delete(_ entry: LogEntry) {
        do {
            try logbook.deleteLogEntry(id: entry.id)
        } catch {
            changeErrorMessage = error.localizedDescription
        }
    }

    #if DEBUG
    private func applyDebugLaunchOptions() {
        if DebugLaunchOptions.addFoodDelay > 0 {
            // A resizable-window session can only start while no sheet is up.
            Task {
                try? await Task.sleep(for: .seconds(DebugLaunchOptions.addFoodDelay))
                addFoodMeal = DebugLaunchOptions.addFoodMeal
            }
        } else {
            addFoodMeal = DebugLaunchOptions.addFoodMeal
        }
        TextLogAvailability.logAvailability()
        if let meal = DebugLaunchOptions.copyMeal {
            copySource = .meal(meal, day)
        }
        isShowingSavedMeals = DebugLaunchOptions.opensSavedMeals
        if let meal = DebugLaunchOptions.saveMeal, savedMealDraft == nil {
            savedMealDraft = .from((try? logbook.summary(for: day))?.entries(in: meal) ?? [])
        }
        if DebugLaunchOptions.editsFirstEntry, editingEntry == nil {
            Task {
                let summary = try? logbook.summary(for: day)
                editingEntry = Meal.allCases.lazy.compactMap { summary?.entries(in: $0).first }.first
            }
        }
    }
    /// Whether a simulator check asked for a screen that setup would cover.
    private var debugOpensAnotherScreen: Bool {
        UserDefaults.standard.bool(forKey: "openWeight") || DebugLaunchOptions.opensSettings || DebugLaunchOptions.addFoodMeal != nil
            || DebugLaunchOptions.editsFirstEntry || DebugLaunchOptions.copyMeal != nil
            || DebugLaunchOptions.opensSavedMeals || DebugLaunchOptions.saveMeal != nil
            || DebugLaunchOptions.textLogSentence != nil
    }

    /// Opens Settings after `-debugSettingsDelay`, since a resizable-window session can
    /// only start while no sheet is up.
    private func openDebugSettingsLater() async {
        guard DebugLaunchOptions.opensSettings, DebugLaunchOptions.settingsDelay > 0 else { return }
        try? await Task.sleep(for: .seconds(DebugLaunchOptions.settingsDelay))
        isShowingSettings = true
    }
    #endif
    /// Reads the launch state once the window opens, rather than while SwiftUI builds it:
    /// a new user goes straight into setup. Then it opens a due Check-in once per launch, so
    /// one missed on its weekday turns up the next time the app opens. Closing it without an
    /// answer leaves it for the next launch.
    private func prepareLaunch() async {
        let isSetupPending = (try? logbook.isSetupPending()) ?? false
        // The units a new user's setup starts in: their earlier choice, or the locale's.
        let setupUnits = (try? logbook.unitSystem()) ?? UnitSystem(locale: locale)
        #if DEBUG
        let opensAnotherScreen = debugOpensAnotherScreen
        if DebugLaunchOptions.runsSetup {
            firstLaunchSetup = (try? logbook.lastSetupAnswers()).map(SetupDraft.init) ?? SetupDraft(units: setupUnits)
        } else if !opensAnotherScreen {
            firstLaunchSetup = isSetupPending ? SetupDraft(units: setupUnits) : nil
        }
        let offersCheckIn = !isSetupPending && !DebugLaunchOptions.runsSetup && !opensAnotherScreen
        #else
        firstLaunchSetup = isSetupPending ? SetupDraft(units: setupUnits) : nil
        let offersCheckIn = !isSetupPending
        #endif
        guard offersCheckIn else { return }
        #if DEBUG
        // A resizable-window session can only start while no sheet is up.
        try? await Task.sleep(for: .seconds(DebugLaunchOptions.checkInDelay))
        #endif
        if case .due(let checkIn) = try? logbook.checkInStatus() {
            launchCheckIn = checkIn
        }
    }

    private func markDay(_ mark: DayMark?) {
        do {
            try logbook.markDay(day, as: mark)
        } catch {
            changeErrorMessage = error.localizedDescription
        }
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

    /// Moves to the new Day at midnight, or when the clock or time zone changes, if the user
    /// was looking at today; the system delivers this on return from the background if the
    /// change happened while suspended.
    private func followMidnight() async {
        let changes = NotificationCenter.default.notifications(named: UIApplication.significantTimeChangeNotification)
        for await _ in changes {
            let wasShowingToday = day == today
            today = logbook.today
            if wasShowingToday {
                day = today
            }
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
