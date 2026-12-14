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

extension TodayPresentationState {
    /// Whether Today already presents a screen, sheet or alert, which an incoming Log link
    /// has to close before its own sheet goes up.
    var isShowingSomething: Bool {
        presentedScreens.contains(where: \.isShowing)
    }

    /// Closes everything Today presents, so a sheet it replaces can go up in its place.
    func dismissAll() {
        for screen in presentedScreens where screen.isShowing {
            screen.dismiss()
        }
    }

    /// Every screen Today presents, with how to tell it's up and how to close it, listed
    /// once so the check and the dismissal can't drift apart. Setup's cover is left alone:
    /// it comes and goes through its own binding.
    private var presentedScreens: [(isShowing: Bool, dismiss: () -> Void)] {
        [
            (isShowingWeight.wrappedValue, { isShowingWeight.wrappedValue = false }),
            (isShowingSavedMeals.wrappedValue, { isShowingSavedMeals.wrappedValue = false }),
            (addFoodMeal.wrappedValue != nil, { addFoodMeal.wrappedValue = nil }),
            (quickAddMeal.wrappedValue != nil, { quickAddMeal.wrappedValue = nil }),
            (editingEntry.wrappedValue != nil, { editingEntry.wrappedValue = nil }),
            (copySource.wrappedValue != nil, { copySource.wrappedValue = nil }),
            (savedMealDraft.wrappedValue != nil, { savedMealDraft.wrappedValue = nil }),
            (isShowingTextLog.wrappedValue, { isShowingTextLog.wrappedValue = false }),
            (isEditingTargets.wrappedValue, { isEditingTargets.wrappedValue = false }),
            (isShowingSettings.wrappedValue, { isShowingSettings.wrappedValue = false }),
            (launchCheckIn.wrappedValue != nil, { launchCheckIn.wrappedValue = nil }),
            (logLink.wrappedValue != nil, { logLink.wrappedValue = nil }),
            (logLinkErrorMessage.wrappedValue != nil, { logLinkErrorMessage.wrappedValue = nil }),
            (loadErrorMessage.wrappedValue != nil, { loadErrorMessage.wrappedValue = nil }),
            (changeErrorMessage.wrappedValue != nil, { changeErrorMessage.wrappedValue = nil }),
        ]
    }
}
