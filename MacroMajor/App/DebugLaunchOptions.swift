#if DEBUG
import Foundation
import MacroMajorKit

/// Launch arguments that open screens without taps, so simulator checks can run from the
/// command line (the Simulator can't be tapped headlessly). Debug builds only:
///
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugAddFoodMeal lunch -debugFoodQuery banana -debugOpenFirstFood YES \
///       -debugPortionUnitIndex 2 -debugPortionAmount 1.5
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugCannedTextLog YES -debugTextLog "2 eggs and toast" -debugTextLogEntry 2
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

    /// Seconds to wait before opening Text log, so `devicectl device appResize start` can
    /// begin first (it refuses while a sheet is up).
    static var textLogDelay: Double {
        UserDefaults.standard.double(forKey: "debugTextLogDelay")
    }

    /// Also opens Choose Food for that entry.
    static var opensTextLogFoodPicker: Bool {
        UserDefaults.standard.bool(forKey: "debugTextLogChooseFood")
    }
}
#endif
