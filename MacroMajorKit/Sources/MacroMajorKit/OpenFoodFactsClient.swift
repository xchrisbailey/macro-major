import Foundation

public enum OpenFoodFactsError: Error, Hashable, Sendable {
    /// Open Food Facts asked the app to slow down (HTTP 429). No requests go out before `retryAt`.
    case rateLimited(retryAt: Date)
    /// Open Food Facts is overloaded or down (HTTP 503). No requests go out before `retryAt`.
    case unavailable(retryAt: Date)
    /// Any other answer the app can't use, such as a 500 or a body it can't read.
    case unexpectedResponse(statusCode: Int)
}

/// Talks to Open Food Facts' v3 product API. Sends only the barcode, the fields it needs and
/// the User-Agent Open Food Facts asks apps for; no cookies, no user data.
///
/// One client should be shared by the whole app: it remembers when Open Food Facts last said
/// to back off and refuses to send anything until then.
public actor OpenFoodFactsClient {
    public struct Configuration: Sendable {
        /// The app's marketing version, for the User-Agent.
        public var appVersion: String
        /// Where Open Food Facts can reach the app's maker, for the User-Agent.
        public var contactEmail: String
        public var baseURL: URL

        public init(
            appVersion: String,
            contactEmail: String,
            baseURL: URL = URL(string: "https://world.openfoodfacts.org")!
        ) {
            self.appVersion = appVersion
            self.contactEmail = contactEmail
            self.baseURL = baseURL
        }

        /// The `AppName/Version (ContactEmail)` form Open Food Facts requires.
        var userAgent: String { "MacroMajor/\(appVersion) (\(contactEmail))" }
    }

    public typealias Transport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    /// Only what's needed to log a product; Open Food Facts asks clients not to fetch whole records.
    static let productFields = [
        "code", "product_name", "product_name_en", "brands",
        "serving_size", "serving_quantity", "serving_quantity_unit",
        "nutriments", "product_quantity", "product_quantity_unit",
    ]

    /// Attempts per lookup, including the first.
    static let maximumAttempts = 3
    /// The first retry's wait; each later one doubles it.
    static let initialBackoff = 1.0
    /// A `Retry-After` longer than this isn't waited out while the user watches a spinner.
    static let longestWaitInFront: TimeInterval = 10
    /// How long to hold off after giving up when Open Food Facts didn't say.
    static let defaultHoldOff: TimeInterval = 60

    private let configuration: Configuration
    private let transport: Transport
    private let sleep: @Sendable (Duration) async throws -> Void
    private let now: @Sendable () -> Date
    private let jitter: @Sendable () -> Double
    /// Set after giving up on a 429 or 503: the error to repeat until its time has passed.
    private var holdOff: OpenFoodFactsError?

    /// `jitter` returns the fraction (0 to 1) added to each backoff wait, so many phones
    /// rate-limited together don't all retry at once.
    public init(
        configuration: Configuration,
        transport: @escaping Transport = OpenFoodFactsClient.urlSessionTransport,
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
        now: @escaping @Sendable () -> Date = { Date() },
        jitter: @escaping @Sendable () -> Double = { Double.random(in: 0...0.5) }
    ) {
        self.configuration = configuration
        self.transport = transport
        self.sleep = sleep
        self.now = now
        self.jitter = jitter
    }

    /// An ephemeral session: no cookies to send back and no responses cached outside the
    /// user database.
    public static let urlSessionTransport: Transport = { request in
        try await session.data(for: request)
    }

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 15
        return URLSession(configuration: configuration)
    }()

    /// The product with `barcode`, or how it was missing. Retries 429 and 503 answers with
    /// growing waits, then holds off; network errors (`URLError`) are thrown as they are.
    func product(for barcode: Barcode) async throws -> OpenFoodFactsProduct.Lookup {
        if let holdOff, now() < holdOff.retryAt { throw holdOff }
        holdOff = nil

        let request = productRequest(for: barcode)
        var attempt = 1
        while true {
            let (data, response) = try await transport(request)
            guard let http = response as? HTTPURLResponse else {
                throw OpenFoodFactsError.unexpectedResponse(statusCode: 0)
            }
            switch http.statusCode {
            case 200:
                return try OpenFoodFactsProduct.lookup(from: data, barcode: barcode)
            case 404:
                // Unknown and invalid codes both answer 404 in v3.
                return .notFound(productName: nil)
            case 429, 503:
                let retryAfter = http.value(forHTTPHeaderField: "Retry-After").flatMap(TimeInterval.init)
                let wait = retryAfter ?? Self.initialBackoff * pow(2, Double(attempt - 1)) * (1 + jitter())
                if attempt < Self.maximumAttempts, wait <= Self.longestWaitInFront {
                    try await sleep(.milliseconds(Int((wait * 1000).rounded())))
                    attempt += 1
                    continue
                }
                let retryAt = now().addingTimeInterval(retryAfter ?? Self.defaultHoldOff)
                let error: OpenFoodFactsError = http.statusCode == 429
                    ? .rateLimited(retryAt: retryAt)
                    : .unavailable(retryAt: retryAt)
                holdOff = error
                throw error
            default:
                throw OpenFoodFactsError.unexpectedResponse(statusCode: http.statusCode)
            }
        }
    }

    private func productRequest(for barcode: Barcode) -> URLRequest {
        var components = URLComponents(
            url: configuration.baseURL.appending(path: "api/v3/product/\(barcode.digits)"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [URLQueryItem(name: "fields", value: Self.productFields.joined(separator: ","))]
        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.httpShouldHandleCookies = false
        request.setValue(configuration.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}

extension OpenFoodFactsError {
    var retryAt: Date {
        switch self {
        case .rateLimited(let date), .unavailable(let date): date
        case .unexpectedResponse: .distantPast
        }
    }
}
