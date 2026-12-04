import Foundation

extension URL {
    /// A URL written in the app's source. A malformed one is a programming error, so it fails
    /// loudly in development and testing rather than handing a broken link to the user.
    static func validated(_ string: String) -> URL {
        guard let url = URL(string: string) else {
            fatalError("Invalid URL: \(string)")
        }
        return url
    }
}
