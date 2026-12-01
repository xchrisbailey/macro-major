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

    /// Opens Settings on launch: `-openSettings YES`.
    static var opensSettings: Bool {
        UserDefaults.standard.bool(forKey: "openSettings")
    }

    /// Opens the setup calculator on launch, filled in from the last run: `-runSetup YES`.
    static var runsSetup: Bool {
        UserDefaults.standard.bool(forKey: "runSetup")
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
}
#endif
