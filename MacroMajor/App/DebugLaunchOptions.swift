#if DEBUG
import Foundation
import MacroMajorKit

/// Launch arguments that open screens without taps, so simulator checks can run from the
/// command line (the Simulator can't be tapped headlessly). Debug builds only:
///
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugAddFoodMeal lunch -debugFoodQuery banana -debugOpenFirstFood YES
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
}
#endif
