#if DEBUG
import Foundation
import MacroMajorKit

/// Launch arguments that open screens without taps, so simulator checks can run from the
/// command line (the Simulator can't be tapped headlessly). Debug builds only:
///
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugAddFoodMeal lunch -debugFoodQuery banana -debugOpenFirstFood YES \
///       -debugPortionUnitIndex 2 -debugPortionAmount 1.5
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor -debugDaysAgo 1 -debugEditFirstEntry YES
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor -debugAddFoodMeal snacks -debugScanBarcode 3017624010701
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor -debugAddFoodMeal dinner -debugOpenFirstSavedMeal YES
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugCannedTextLog YES -debugTextLog "2 eggs and toast" -debugTextLogEntry 2
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugLogLink "macromajor://log?name=Shakshuka&calories=320&servings=1.5"
enum DebugLaunchOptions {
    /// Opens the log this many Days before today. (A negative launch-argument value would
    /// be read as another argument's name, so past Days are counted up.)
    static var daysAgo: Int {
        UserDefaults.standard.integer(forKey: "debugDaysAgo")
    }

    /// Opens the Edit sheet for the shown Day's first Log entry.
    static var editsFirstEntry: Bool {
        UserDefaults.standard.bool(forKey: "debugEditFirstEntry")
    }

    /// Opens the Copy sheet for this Meal of the shown Day.
    static var copyMeal: Meal? {
        UserDefaults.standard.string(forKey: "debugCopyMeal").flatMap(Meal.init(rawValue:))
    }

    /// Opens the Add food sheet for this Meal on launch.
    static var addFoodMeal: Meal? {
        UserDefaults.standard.string(forKey: "debugAddFoodMeal").flatMap(Meal.init(rawValue:))
    }

    /// Types this into the search box when the Add food sheet opens.
    static var foodQuery: String? {
        UserDefaults.standard.string(forKey: "debugFoodQuery")
    }

    /// Opens the first search result once results arrive.
    static var opensFirstFood: Bool {
        UserDefaults.standard.bool(forKey: "debugOpenFirstFood")
    }

    /// Opens the Saved meals list on launch: `-debugOpenSavedMeals YES`.
    static var opensSavedMeals: Bool {
        UserDefaults.standard.bool(forKey: "debugOpenSavedMeals")
    }

    /// Opens the editor for the first Saved meal once the Saved meals list loads.
    static var editsFirstSavedMeal: Bool {
        UserDefaults.standard.bool(forKey: "debugEditFirstSavedMeal")
    }

    /// Opens "Save as Saved meal" for this Meal of the shown Day.
    static var saveMeal: Meal? {
        UserDefaults.standard.string(forKey: "debugSaveMeal").flatMap(Meal.init(rawValue:))
    }

    /// Opens the first Saved meal in the Add food sheet, ready to log.
    static var opensFirstSavedMeal: Bool {
        UserDefaults.standard.bool(forKey: "debugOpenFirstSavedMeal")
    }

    /// Removes the last item on the Log Saved meal screen, to show an adjusted log.
    static var dropsLastSavedMealItem: Bool {
        UserDefaults.standard.bool(forKey: "debugDropLastSavedMealItem")
    }

    /// Opens the Portion of the first item on the Log Saved meal screen.
    static var adjustsFirstSavedMealItem: Bool {
        UserDefaults.standard.bool(forKey: "debugAdjustFirstSavedMealItem")
    }

    /// Opens Settings on launch: `-openSettings YES`.
    static var opensSettings: Bool {
        UserDefaults.standard.bool(forKey: "openSettings")
    }

    /// Opens Weight on launch: `-openWeight YES`.
    static var opensWeight: Bool {
        UserDefaults.standard.bool(forKey: "openWeight")
    }

    /// Seconds to wait before `-openSettings` opens it: `-debugSettingsDelay 15`, so
    /// `devicectl device appResize start` can run first.
    static var settingsDelay: Double {
        UserDefaults.standard.double(forKey: "debugSettingsDelay")
    }

    /// Pushes Sources and Licenses in Settings: `-openSettings YES -debugOpenAttribution YES`.
    static var opensAttribution: Bool {
        UserDefaults.standard.bool(forKey: "debugOpenAttribution")
    }

    /// Writes both export files when Settings opens and logs where, since the share sheet
    /// can't be driven headlessly: `-openSettings YES -debugWriteExport YES`.
    static var writesExport: Bool {
        UserDefaults.standard.bool(forKey: "debugWriteExport")
    }

    /// Offers this Log link on launch, as `.onOpenURL` would: `-debugLogLink "macromajor://log?..."`.
    /// The Simulator's system "Open in Macro Major?" prompt can't be tapped headlessly.
    static var logLink: String? {
        UserDefaults.standard.string(forKey: "debugLogLink")
    }

    /// Seconds to wait before offering that Log link: `-debugLogLinkDelay 8`, so
    /// `devicectl device appResize start` can begin first.
    static var logLinkDelay: Double {
        UserDefaults.standard.double(forKey: "debugLogLinkDelay")
    }

    /// A second Log link, offered a few seconds after `-debugLogLink`, so a link replacing
    /// the sheet the first one opened can be checked headlessly: the system "Open in"
    /// prompt for `simctl openurl` can't be tapped.
    static var secondLogLink: String? {
        UserDefaults.standard.string(forKey: "debugSecondLogLink")
    }

    /// Opens the setup calculator on launch, filled in from the last run: `-runSetup YES`.
    static var runsSetup: Bool {
        UserDefaults.standard.bool(forKey: "runSetup")
    }

    /// Seconds to wait before skipping Setup as its Skip button does: `-debugSkipSetupAfter 6`.
    /// Lets a Log link held for Setup be seen taking the first sheet, which can't be tapped
    /// through headlessly.
    static var skipSetupDelay: Double {
        UserDefaults.standard.double(forKey: "debugSkipSetupAfter")
    }

    /// Opens the New Custom food form from the Add food sheet: `-debugNewCustomFood YES`.
    static var opensNewCustomFood: Bool {
        UserDefaults.standard.bool(forKey: "debugNewCustomFood")
    }

    /// Opens the Edit Custom food form from the Portion screen of a Custom food:
    /// `-debugEditCustomFood YES` (with `-debugOpenFirstFood YES`).
    static var opensEditCustomFood: Bool {
        UserDefaults.standard.bool(forKey: "debugEditCustomFood")
    }

    /// Opens the New Recipe form from the Add food sheet: `-debugNewRecipe YES`.
    static var opensNewRecipe: Bool {
        UserDefaults.standard.bool(forKey: "debugNewRecipe")
    }

    /// Opens the Edit Recipe form from the Portion screen of a Recipe:
    /// `-debugEditRecipe YES` (with `-debugOpenFirstFood YES`).
    static var opensEditRecipe: Bool {
        UserDefaults.standard.bool(forKey: "debugEditRecipe")
    }

    /// Pushes ingredient search when the Recipe form opens and types this into it:
    /// `-debugIngredientQuery oats` (with `-debugNewRecipe YES`).
    static var ingredientQuery: String? {
        UserDefaults.standard.string(forKey: "debugIngredientQuery")
    }

    /// Opens the first ingredient search result: `-debugOpenFirstIngredient YES` (with
    /// `-debugIngredientQuery`).
    static var opensFirstIngredient: Bool {
        UserDefaults.standard.bool(forKey: "debugOpenFirstIngredient")
    }

    /// Opens the barcode scanner from the Add food sheet: `-debugOpenScanner YES`.
    static var opensScanner: Bool {
        UserDefaults.standard.bool(forKey: "debugOpenScanner") || scanBarcode != nil
    }

    /// Opens the scanner and looks this barcode up as if it had been scanned:
    /// `-debugScanBarcode 3017624010701` (with `-debugAddFoodMeal`).
    static var scanBarcode: String? {
        UserDefaults.standard.string(forKey: "debugScanBarcode")
    }

    /// Picks this unit on the Portion screen, by position: 0 grams, 1 ounces, then Measures.
    static var portionUnitIndex: Int? {
        UserDefaults.standard.object(forKey: "debugPortionUnitIndex").flatMap { _ in
            UserDefaults.standard.integer(forKey: "debugPortionUnitIndex")
        }
    }

    /// Turns Health sync on at launch, as the Settings toggle does: `-debugTurnOnHealthSync YES`.
    static var turnsOnHealthSync: Bool {
        UserDefaults.standard.bool(forKey: "debugTurnOnHealthSync")
    }

    /// Writes a plain body-mass reading of this many kilograms to Health at launch, the way
    /// a smart scale's app would (no sync identifier). Install a second copy under another
    /// bundle id (`PRODUCT_BUNDLE_IDENTIFIER=…Scale`) so Health sees it as another app:
    /// `-debugScaleReadingKilograms 81.3`.
    static var scaleReadingKilograms: Double? {
        UserDefaults.standard.object(forKey: "debugScaleReadingKilograms").flatMap { _ in
            UserDefaults.standard.double(forKey: "debugScaleReadingKilograms")
        }
    }

    /// Types this amount on the Portion screen.
    static var portionAmount: Double? {
        UserDefaults.standard.object(forKey: "debugPortionAmount").flatMap { _ in
            UserDefaults.standard.double(forKey: "debugPortionAmount")
        }
    }

    /// Opens Text log on launch, types this sentence and finds its foods.
    static var textLogSentence: String? {
        UserDefaults.standard.string(forKey: "debugTextLog")
    }

    /// Uses fixed Text log items instead of the on-device model, and offers Text log even
    /// where the model isn't available (the Simulator, usually).
    static var usesCannedTextLog: Bool {
        UserDefaults.standard.bool(forKey: "debugCannedTextLog")
    }

    /// Opens this proposed entry, by position, once the proposal arrives.
    static var textLogEntryIndex: Int? {
        UserDefaults.standard.object(forKey: "debugTextLogEntry").flatMap { _ in
            UserDefaults.standard.integer(forKey: "debugTextLogEntry")
        }
    }

    /// Seconds to wait before opening the Add food sheet: `-debugAddFoodDelay 15`, so
    /// `devicectl device appResize start` can begin first (it refuses while a sheet is up).
    static var addFoodDelay: Double {
        UserDefaults.standard.double(forKey: "debugAddFoodDelay")
    }

    /// Seconds to wait before opening Text log, so `devicectl device appResize start` can
    /// begin first (it refuses while a sheet is up).
    static var textLogDelay: Double {
        UserDefaults.standard.double(forKey: "debugTextLogDelay")
    }

    /// Seconds to wait before offering a due Check-in on launch: `-debugCheckInDelay 20`,
    /// so `devicectl device appResize start` can begin first.
    static var checkInDelay: Double {
        UserDefaults.standard.double(forKey: "debugCheckInDelay")
    }

    /// Also opens Choose Food for that entry.
    static var opensTextLogFoodPicker: Bool {
        UserDefaults.standard.bool(forKey: "debugTextLogChooseFood")
    }
}
#endif
