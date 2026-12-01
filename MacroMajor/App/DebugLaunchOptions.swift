#if DEBUG
import Foundation
import MacroMajorKit

/// Launch arguments that open screens without taps, so simulator checks can run from the
/// command line (the Simulator can't be tapped headlessly). Debug builds only:
///
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugAddFoodMeal lunch -debugFoodQuery banana -debugOpenFirstFood YES
enum DebugLaunchOptions {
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
}
#endif
