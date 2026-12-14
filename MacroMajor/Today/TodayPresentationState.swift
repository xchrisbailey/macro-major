import MacroMajorKit
import SwiftUI

/// Everything Today can present, bundled so the presentation modifier takes one value
/// rather than a dozen bindings.
struct TodayPresentationState {
    let isShowingWeight: Binding<Bool>
    let isShowingSavedMeals: Binding<Bool>
    let addFoodMeal: Binding<Meal?>
    let quickAddMeal: Binding<Meal?>
    let editingEntry: Binding<LogEntry?>
    let copySource: Binding<CopySource?>
    let savedMealDraft: Binding<SavedMealDraft?>
    let isShowingTextLog: Binding<Bool>
    let isEditingTargets: Binding<Bool>
    let isShowingSettings: Binding<Bool>
    let launchCheckIn: Binding<CheckIn?>
    let firstLaunchSetup: Binding<SetupDraft?>
    let loadErrorMessage: Binding<String?>
    let changeErrorMessage: Binding<String?>
    let logLink: Binding<IncomingLogLink?>
    let logLinkErrorMessage: Binding<String?>
}