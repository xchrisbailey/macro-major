#if DEBUG
import Foundation

/// Branded foods asset-pack checks on the Simulator, where there's no Apple-hosted pack:
///
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor \
///       -debugBrandedFoods downloading -debugAddFoodMeal lunch -debugFoodQuery kefir
///     xcrun simctl launch <udid> com.xchrisbailey.MacroMajor -debugRemoveBrandedFoodsPack YES
extension DebugLaunchOptions {
    /// Holds the branded foods asset pack in one state instead of using Background Assets.
    static var brandedFoods: CannedBrandedFoodsSource.Mode? {
        UserDefaults.standard.string(forKey: "debugBrandedFoods").flatMap(CannedBrandedFoodsSource.Mode.init(rawValue:))
    }

    /// Deletes the downloaded branded foods asset pack at launch, so the next launch
    /// downloads it again (from `ba-serve` when a URL override is set).
    static var removesBrandedFoodsPack: Bool {
        UserDefaults.standard.bool(forKey: "debugRemoveBrandedFoodsPack")
    }
}
#endif
