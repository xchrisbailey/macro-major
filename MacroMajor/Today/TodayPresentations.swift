import MacroMajorKit
import SwiftUI

/// The screens, sheets, covers and alerts Today opens.
struct TodayPresentations: ViewModifier {
    let logbook: Logbook
    let search: FoodSearch
    let day: Day
    /// Passed to TargetsForm, so saving edits replaces the Day's current Targets.
    let currentTargets: Targets?
    let state: TodayPresentationState
    let entryCount: (CopySource) -> Int
    let onCopied: (Day) -> Void
    let onLogLinkLogged: (Day) -> Void
    let onSkipSetup: () -> Void
    let onSetupDismiss: () -> Void

    func body(content: Content) -> some View {
        content
            .navigationDestination(isPresented: state.isShowingWeight) {
                WeightView(logbook: logbook)
            }
            .navigationDestination(isPresented: state.isShowingSavedMeals) {
                SavedMealsView(logbook: logbook, search: search)
            }
            .sheet(item: state.addFoodMeal) { meal in
                FoodSearchSheet(search: search, logbook: logbook, day: day, meal: meal)
            }
            .sheet(item: state.quickAddMeal) { meal in
                QuickAddForm(logbook: logbook, day: day, meal: meal)
            }
            .sheet(item: state.editingEntry) { entry in
                EditLogEntryForm(entry: entry, logbook: logbook, search: search)
            }
            .sheet(item: state.copySource) { source in
                CopyToDayForm(logbook: logbook, source: source, entryCount: entryCount(source), onCopied: onCopied)
            }
            .sheet(item: state.savedMealDraft) { draft in
                SavedMealEditor(logbook: logbook, search: search, draft: draft)
            }
            .sheet(isPresented: state.isShowingTextLog) {
                TextLogSheet(
                    textLog: .onDevice(search: search),
                    logbook: logbook,
                    day: day,
                    meal: .suggested(at: .now, calendar: logbook.calendar)
                )
            }
            .sheet(isPresented: state.isEditingTargets) {
                TargetsForm(logbook: logbook, day: day, current: currentTargets)
            }
            .sheet(isPresented: state.isShowingSettings) {
                SettingsView(logbook: logbook)
            }
            .sheet(item: state.launchCheckIn) { checkIn in
                CheckInSheet(logbook: logbook, checkIn: checkIn)
            }
            .sheet(item: state.logLink) { incoming in
                LogLinkSheet(link: incoming.link, logbook: logbook, onLogged: onLogLinkLogged)
                    // A second link replaces the first while its sheet is still going away,
                    // and SwiftUI would keep the first one's typed values without this.
                    .id(incoming.id)
            }
            .fullScreenCover(item: state.firstLaunchSetup, onDismiss: onSetupDismiss) { draft in
                SetupView(logbook: logbook, draft: draft, onSkip: onSkipSetup)
            }
            .alert("Can't load this Day", item: state.loadErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .alert("Can't change the log", item: state.changeErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .alert("Can't open this Log link", item: state.logLinkErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
    }
}
