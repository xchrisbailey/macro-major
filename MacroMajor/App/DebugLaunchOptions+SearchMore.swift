#if DEBUG
import Foundation

/// "Search more" checks without taps or real requests:
///
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugAddFoodMeal lunch -debugFoodQuery "greek yogurt" -debugSearchMore YES \
///       -debugOpenFoodFactsSearch rateLimited
extension DebugLaunchOptions {
    /// Presses "Search more" once local results for `-debugFoodQuery` arrive.
    static var searchesMore: Bool {
        UserDefaults.standard.bool(forKey: "debugSearchMore")
    }

    /// Answers Open Food Facts name searches with a canned reply instead of the network.
    nonisolated static var cannedOpenFoodFactsSearch: CannedOpenFoodFactsSearch? {
        UserDefaults.standard.string(forKey: "debugOpenFoodFactsSearch").flatMap(CannedOpenFoodFactsSearch.init(rawValue:))
    }
}
#endif
