#if DEBUG
import Foundation
import MacroMajorKit

/// Canned Search-a-licious replies for simulator checks, so each state can be seen without
/// spending Open Food Facts' allowance of 10 searches a minute. Barcode lookups still go out.
nonisolated enum CannedOpenFoodFactsSearch: String, Sendable {
    case results, empty, rateLimited, unavailable, offline

    func transport(fallingBackTo network: @escaping OpenFoodFactsClient.Transport) -> OpenFoodFactsClient.Transport {
        { request in
            guard let url = request.url, url.host() == "search.openfoodfacts.org" else {
                return try await network(request)
            }
            try await Task.sleep(for: .milliseconds(600))
            switch self {
            case .results: return Self.reply(200, body: Self.resultsBody, for: url)
            case .empty: return Self.reply(200, body: #"{"hits":[],"count":0}"#, for: url)
            case .rateLimited: return Self.reply(429, body: "", headers: ["Retry-After": "45"], for: url)
            case .unavailable: return Self.reply(503, body: "", headers: ["Retry-After": "120"], for: url)
            case .offline: throw URLError(.notConnectedToInternet)
            }
        }
    }

    private static func reply(
        _ statusCode: Int,
        body: String,
        headers: [String: String] = [:],
        for url: URL
    ) -> (Data, URLResponse) {
        let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: "HTTP/1.1", headerFields: headers)
        return (Data(body.utf8), response ?? URLResponse())
    }

    /// Trimmed from a real "greek yogurt" search.
    private static let resultsBody = """
        {"hits":[\
        {"code":"0036632078896","brands":["dannon"],"product_quantity":150.0,"product_quantity_unit":"g",\
        "serving_quantity":150.0,"serving_quantity_unit":"g","nutriments":{"energy-kcal_100g":74.9,"fat_100g":2.0,\
        "saturated-fat_100g":1.33,"carbohydrates_100g":9.33,"sugars_100g":8.45,"proteins_100g":4.89,"sodium_100g":2.2e-05},\
        "product_name":"Greek Yogurt"},\
        {"code":"0818290016621","brands":["chobani"],"nutriments":{"energy-kcal_100g":86.7,"fat_100g":1.67,\
        "saturated-fat_100g":1.0,"carbohydrates_100g":11.3,"sugars_100g":9.33,"proteins_100g":7.33,"sodium_100g":0.0567},\
        "product_name":"Greek Yogurt"},\
        {"code":"9310653103609","brands":["xx:Chobani"],"product_quantity":907.0,"product_quantity_unit":"g",\
        "serving_quantity":153.0,"serving_quantity_unit":"g","nutriments":{"energy-kcal_100g":77.0,"fat_100g":1.0,\
        "carbohydrates_100g":10.0,"sugars_100g":9.2,"proteins_100g":8.1},"product_name":"Greek Yogurt"},\
        {"code":"0070470384146","brands":["yoplait"],"nutriments":{"energy-kcal_100g":58.8,"fat_100g":0.0,\
        "carbohydrates_100g":4.12,"sugars_100g":4.12,"proteins_100g":9.41},\
        "product_name":"Greek 100 Protein Vanilla Fat Free Yogurt With A Very Long Name For Wrapping"}\
        ]}
        """
}
#endif
