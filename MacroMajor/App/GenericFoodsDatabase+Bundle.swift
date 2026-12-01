import Foundation
import MacroMajorKit
import OSLog

extension GenericFoodsDatabase {
    /// The Generic foods database shipped in the app bundle, or `nil` if it's missing or
    /// unreadable; search then falls back to the user's history alone.
    static func bundled() -> GenericFoodsDatabase? {
        guard let url = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) else {
            Logger.foodData.error("The Generic foods database isn't in the app bundle")
            return nil
        }
        do {
            return try open(at: url)
        } catch {
            Logger.foodData.error("Can't open the Generic foods database: \(error)")
            return nil
        }
    }
}
