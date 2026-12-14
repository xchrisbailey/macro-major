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
    /// An incoming Log link showing its confirmation sheet.
    @State private var logLink: IncomingLogLink?
    /// A Log link waiting for the way to clear: Setup's cover, or the sheet it replaces.
    @State private var logLinkInbox = LogLinkInbox()
    /// An invalid Log link, explained in an alert.
    @State private var logLinkErrorMessage: String?

    init(logbook: Logbook, genericFoods: GenericFoodsDatabase?, brandedFoods: BrandedFoodsState = .notDownloaded) {
        self.logbook = logbook
        self.genericFoods = genericFoods
        self.brandedFoods = brandedFoods
        let today = logbook.today
        _today = State(initialValue: today)
        #if DEBUG
        _day = State(initialValue: today.adding(days: -DebugLaunchOptions.daysAgo, calendar: logbook.calendar))
        // Lets simulator checks open straight to Weight: `simctl launch <udid> <bundle id> -openWeight YES`.
        // Settings and setup have their own options in DebugLaunchOptions. Setup wins, so it isn't
        // replaced by a screen another option opens.
        _isShowingWeight = State(initialValue: DebugLaunchOptions.opensWeight && !DebugLaunchOptions.runsSetup)
        _isShowingSettings = State(
            initialValue: DebugLaunchOptions.opensSettings
                && DebugLaunchOptions.settingsDelay == 0
                && !DebugLaunchOptions.runsSetup
        )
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

    /// The open screens and sheets, bundled for `TodayPresentations`.
    private var presentationState: TodayPresentationState {
        TodayPresentationState(
            isShowingWeight: $isShowingWeight,
            isShowingSavedMeals: $isShowingSavedMeals,
            addFoodMeal: $addFoodMeal,
            quickAddMeal: $quickAddMeal,
            editingEntry: $editingEntry,
            copySource: $copySource,
            savedMealDraft: $savedMealDraft,
            isShowingTextLog: $isShowingTextLog,
            isEditingTargets: $isEditingTargets,
            isShowingSettings: $isShowingSettings,
            launchCheckIn: $launchCheckIn,
            firstLaunchSetup: $firstLaunchSetup,
            loadErrorMessage: $loadErrorMessage,
            changeErrorMessage: $changeErrorMessage,
            logLink: $logLink,
            logLinkErrorMessage: $logLinkErrorMessage
        )
    }

    var body: some View {
        NavigationStack {
            TodayLogList(
                logbook: logbook,
                day: day,
                today: today,
                summary: summary,
                isWide: isWide,
                logAgainTitle: logAgainTitle,
                onEditTargets: editTargets,
                onAddFood: { addFoodMeal = $0 },
                onQuickAdd: { quickAddMeal = $0 },
                onEditEntry: { editingEntry = $0 },
                onLogAgain: logAgain,
                onDelete: delete,
                onCopy: { copySource = .meal($0, day) },
                onSave: saveAsSavedMeal
            )
            .navigationTitle(day.title(relativeTo: today, calendar: logbook.calendar))
            .toolbar {
                TodayToolbar(
                    summary: summary,
                    day: $day,
                    today: today,
                    calendar: logbook.calendar,
                    locale: locale,
                    onEditTargets: editTargets,
                    onShowWeight: showWeight,
                    onShowSettings: showSettings,
                    onCopyDay: copyDay,
                    onShowSavedMeals: showSavedMeals,
                    onMarkDay: markDay,
                    onShowTextLog: showTextLog
                )
            }
            .modifier(TodayPresentations(
                logbook: logbook,
                search: search,
                day: day,
                currentTargets: summary?.targets,
                state: presentationState,
                entryCount: entryCount,
                onCopied: show,
                onLogLinkLogged: show,
                onSkipSetup: skipSetup,
                onSetupDismiss: setupDismissed
            ))
            .sensoryFeedback(.success, trigger: loggedAgainCount)
            .task(id: day) { await observeSummary() }
            #if DEBUG
            .task { await skipDebugSetupLater() }
            .task { await applyDebugLaunchOptions() }
            .task { await openDebugTextLog() }
            .task { await openDebugSettingsLater() }
            #endif
            .task { await followMidnight() }
            .task { await prepareLaunch() }
            .onOpenURL(perform: openLogLink)
        }
        .onDashboardWidthChange { isWide = $0 }
    }

    private func editTargets() {
        isEditingTargets = true
    }

    private func showTextLog() {
        isShowingTextLog = true
    }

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
        // A Log link that arrived at launch takes the first sheet.
        guard logLinkInbox.isEmpty, logLink == nil else { return }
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

    /// Setup has gone, whether it was completed or skipped: a link held for it can go up.
    private func setupDismissed() {
        if wantsManualTargets {
            wantsManualTargets = false
            // A waiting Log link has the first sheet; Targets stay in the toolbar.
            if logLinkInbox.isEmpty {
                isEditingTargets = true
            }
        }
        deliver(logLinkInbox.setupFinished())
    }

    /// Offers an incoming Log link for confirmation. A new user finishes setup first, so a
    /// link that opens the app for the first time waits rather than opening under setup.
    private func openLogLink(_ url: URL) {
        let result: Result<LogLink, LogLinkError>
        do {
            result = .success(try LogLink(url: url, calendar: logbook.calendar))
        } catch {
            result = .failure(error)
        }
        let isSetupShowing = firstLaunchSetup != nil || (try? logbook.isSetupPending()) == true
        deliver(logLinkInbox.receive(result, isSetupShowing: isSetupShowing, isShowingOther: isShowingSomething))
    }

    /// Carries out what the inbox asks: shows a link straight away, or closes what Today
    /// presents and shows the waiting link once it has gone, because SwiftUI drops a sheet
    /// presented while the sheet or cover it replaces is still dismissing.
    private func deliver(_ step: LogLinkInbox.Step) {
        switch step {
        case .show(let result):
            show(result)
        case .afterDismissal:
            dismissOpenScreens()
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                deliver(logLinkInbox.dismissalFinished())
            }
        case .hold, .nothing:
            break
        }
    }

    private func show(_ result: Result<LogLink, LogLinkError>) {
        switch result {
        case .success(let link):
            logLink = IncomingLogLink(link: link)
        case .failure(let error):
            logLinkErrorMessage = error.message
        }
    }

    /// Whether Today already presents a screen, sheet or alert, which an incoming Log link
    /// has to close before its own sheet goes up.
    private var isShowingSomething: Bool {
        isShowingWeight || isShowingSavedMeals || addFoodMeal != nil
            || quickAddMeal != nil || editingEntry != nil || copySource != nil
            || savedMealDraft != nil || isShowingTextLog || isEditingTargets
            || isShowingSettings || launchCheckIn != nil
            || logLink != nil || logLinkErrorMessage != nil
            || loadErrorMessage != nil || changeErrorMessage != nil
    }

    private func dismissOpenScreens() {
        isShowingWeight = false
        isShowingSavedMeals = false
        addFoodMeal = nil
        quickAddMeal = nil
        editingEntry = nil
        copySource = nil
        savedMealDraft = nil
        isShowingTextLog = false
        isEditingTargets = false
        isShowingSettings = false
        launchCheckIn = nil
        logLink = nil
        logLinkErrorMessage = nil
        loadErrorMessage = nil
        changeErrorMessage = nil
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

#if DEBUG
extension TodayView {
    /// Applies the launch options that open a screen, from `.task` so the window is already up.
    private func applyDebugLaunchOptions() async {
        TextLogAvailability.logAvailability()
        // Setup wins over the options that open another screen.
        guard !DebugLaunchOptions.runsSetup else { return }
        if let meal = DebugLaunchOptions.copyMeal {
            copySource = .meal(meal, day)
        }
        isShowingSavedMeals = DebugLaunchOptions.opensSavedMeals
        if let meal = DebugLaunchOptions.saveMeal, savedMealDraft == nil {
            savedMealDraft = .from((try? logbook.summary(for: day))?.entries(in: meal) ?? [])
        }
        if DebugLaunchOptions.editsFirstEntry, editingEntry == nil {
            let summary = try? logbook.summary(for: day)
            editingEntry = Meal.allCases.lazy.compactMap { summary?.entries(in: $0).first }.first
        }
        if DebugLaunchOptions.addFoodDelay > 0 {
            // A resizable-window session can only start while no sheet is up.
            try? await Task.sleep(for: .seconds(DebugLaunchOptions.addFoodDelay))
        }
        addFoodMeal = DebugLaunchOptions.addFoodMeal
        if let text = DebugLaunchOptions.logLink, let url = URL(string: text) {
            if DebugLaunchOptions.logLinkDelay > 0 {
                // A resizable-window session can only start while no sheet is up.
                try? await Task.sleep(for: .seconds(DebugLaunchOptions.logLinkDelay))
            }
            openLogLink(url)
        }
        if let text = DebugLaunchOptions.secondLogLink, let url = URL(string: text) {
            // Long enough for the first link's sheet to be up, so this one replaces it.
            try? await Task.sleep(for: .seconds(3))
            openLogLink(url)
        }
    }

    /// Skips Setup as its Skip button does, so a Log link held for it can be watched taking
    /// the first sheet: `-debugSkipSetupAfter 6` with Setup up, from a first launch or
    /// `-runSetup YES`.
    private func skipDebugSetupLater() async {
        guard DebugLaunchOptions.skipSetupDelay > 0 else { return }
        try? await Task.sleep(for: .seconds(DebugLaunchOptions.skipSetupDelay))
        guard firstLaunchSetup != nil else { return }
        skipSetup()
    }

    /// Whether a simulator check asked for a screen that setup would cover.
    private var debugOpensAnotherScreen: Bool {
        DebugLaunchOptions.opensWeight || DebugLaunchOptions.opensSettings || DebugLaunchOptions.addFoodMeal != nil
            || DebugLaunchOptions.editsFirstEntry || DebugLaunchOptions.copyMeal != nil
            || DebugLaunchOptions.opensSavedMeals || DebugLaunchOptions.saveMeal != nil
            || DebugLaunchOptions.textLogSentence != nil
    }

    private func openDebugTextLog() async {
        guard DebugLaunchOptions.textLogSentence != nil, !DebugLaunchOptions.runsSetup else { return }
        // A resizable-window session can only start while no sheet is up.
        try? await Task.sleep(for: .seconds(DebugLaunchOptions.textLogDelay))
        isShowingTextLog = true
    }

    /// Opens Settings after `-debugSettingsDelay`, since a resizable-window session can
    /// only start while no sheet is up.
    private func openDebugSettingsLater() async {
        guard DebugLaunchOptions.opensSettings, DebugLaunchOptions.settingsDelay > 0,
              !DebugLaunchOptions.runsSetup
        else { return }
        try? await Task.sleep(for: .seconds(DebugLaunchOptions.settingsDelay))
        isShowingSettings = true
    }
}
#endif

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