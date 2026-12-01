import Foundation
import MacroMajorKit

extension OpenFoodFactsClient {
    /// The one client the app shares, so a backoff Open Food Facts asks for applies to every
    /// lookup and every window.
    static let app = OpenFoodFactsClient(configuration: .init(
        appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0",
        contactEmail: supportEmail
    ))

    // TODO: Replace with the real support address before launch; Open Food Facts uses it to
    // reach the app's maker about its traffic.
    private static let supportEmail = "support@example.com"
}
