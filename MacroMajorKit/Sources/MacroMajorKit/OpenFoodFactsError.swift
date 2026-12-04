import Foundation

public enum OpenFoodFactsError: Error, Hashable, Sendable {
    /// Open Food Facts asked the app to slow down (HTTP 429). No requests go out before `retryAt`.
    case rateLimited(retryAt: Date)
    /// Open Food Facts is overloaded or down (HTTP 503). No requests go out before `retryAt`.
    case unavailable(retryAt: Date)
    /// Any other answer the app can't use, such as a 500 or a body it can't read.
    case unexpectedResponse(statusCode: Int)
}

extension OpenFoodFactsError {
    var retryAt: Date {
        switch self {
        case .rateLimited(let date), .unavailable(let date): date
        case .unexpectedResponse: .distantPast
        }
    }
}
