import SwiftUI

/// The Sources and Licenses screen and the licence texts pushed from it.
enum AttributionRoute: Hashable {
    case sources
    case license(BundledLicense)
}

extension View {
    /// Lets any NavigationLink in this stack open the Sources and Licenses screen.
    func attributionDestinations() -> some View {
        navigationDestination(for: AttributionRoute.self) { route in
            switch route {
            case .sources: AttributionView()
            case .license(let license): LicenseTextView(license: license)
            }
        }
    }
}
