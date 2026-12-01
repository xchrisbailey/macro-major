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

    /// Picks this unit on the Portion screen, by position: 0 grams, 1 ounces, then Measures.
    static var portionUnitIndex: Int? {
        UserDefaults.standard.object(forKey: "debugPortionUnitIndex").flatMap { _ in
            UserDefaults.standard.integer(forKey: "debugPortionUnitIndex")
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
