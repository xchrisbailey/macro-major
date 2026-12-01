import Foundation
import MacroMajorKit
import Synchronization

/// Stands in for Open Food Facts' servers: replies with canned responses in order and records
/// every request and every backoff wait, so tests never touch the network or really sleep.
final class FakeOpenFoodFacts: Sendable {
    enum Reply {
        case status(Int, body: String, headers: [String: String] = [:])
        case offline
    }

    private let replies: Mutex<[Reply]>
    private let recordedRequests = Mutex<[URLRequest]>([])
    private let recordedSleeps = Mutex<[Duration]>([])
    let clock: TestClock

    init(_ replies: [Reply] = [], clock: TestClock = TestClock("2026-12-01T12:00:00-05:00")) {
        self.replies = Mutex(replies)
        self.clock = clock
    }

    var requests: [URLRequest] { recordedRequests.withLock { $0 } }
    var sleeps: [Duration] { recordedSleeps.withLock { $0 } }

    func enqueue(_ reply: Reply) {
        replies.withLock { $0.append(reply) }
    }

    func client(appVersion: String = "1.2") -> OpenFoodFactsClient {
        OpenFoodFactsClient(
            configuration: .init(appVersion: appVersion, contactEmail: "support@example.com"),
            transport: { request in try self.send(request) },
            sleep: { duration in self.recordedSleeps.withLock { $0.append(duration) } },
            now: { self.clock.now },
            jitter: { 0 }
        )
    }

    private func send(_ request: URLRequest) throws -> (Data, URLResponse) {
        recordedRequests.withLock { $0.append(request) }
        let reply = replies.withLock { $0.isEmpty ? nil : $0.removeFirst() }
        switch reply {
        case .status(let code, let body, let headers):
            let response = HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: "HTTP/1.1", headerFields: headers)!
            return (Data(body.utf8), response)
        case .offline, nil:
            throw URLError(.notConnectedToInternet)
        }
    }
}

/// Real response shapes captured from the v3 product API, trimmed to the requested fields.
enum OpenFoodFactsResponses {
    /// Nutella: per-100 g values only, no serving, a 400 g jar.
    static let nutella = """
        {"code":"3017624010701","errors":[],"product":{"brands":"Ferrero","code":"3017624010701",\
        "nutriments":{"carbohydrates_100g":57.5,"energy-kcal_100g":539,"energy_100g":2228,"fat_100g":30.9,\
        "proteins_100g":6.3,"salt_100g":0.1075,"saturated-fat_100g":10.6,"sodium_100g":0.043,"sugars_100g":56.3,\
        "added-sugars_modifier":"~","energy-kcal_unit":"kcal"},\
        "nutrition_data_per":"100g","product_name":"Nutella","product_name_en":"Nutella",\
        "product_quantity":400,"product_quantity_unit":"g","quantity":"400.0 g"},\
        "result":{"id":"product_found","lc_name":"Product found","name":"Product found"},"status":"success","warnings":[]}
        """

    /// A yogurt cup labelled per serving, energy in kJ only, quantities sent as strings.
    static let yogurt = """
        {"code":"0894700010045","errors":[],"product":{"brands":"Chobani, Chobani Inc.","code":"0894700010045",\
        "nutriments":{"energy-kj_100g":276,"proteins_100g":10,"carbohydrates_100g":4,"fat_100g":0,\
        "fiber_100g":0,"sugars_100g":4,"salt_100g":0.0925,\
        "proteins_serving":15,"energy-kj_serving":414},\
        "nutrition_data_per":"serving","product_name":"Plain Non-Fat Greek Yogurt",\
        "serving_size":"1 container (150 g)","serving_quantity":"150","serving_quantity_unit":"g",\
        "product_quantity":"150","product_quantity_unit":"g"},\
        "result":{"id":"product_found"},"status":"success","warnings":[]}
        """

    /// Open Food Facts knows the product but not its nutrition.
    static let noNutrition = """
        {"code":"5000000000001","errors":[],"product":{"code":"5000000000001","product_name":"Mystery bar",\
        "nutriments":{}},"result":{"id":"product_found"},"status":"success","warnings":[]}
        """

    /// A name search on Search-a-licious, shaped like a real "greek yogurt" answer: brands as
    /// lowercase tags (one with a language prefix), one hit with a code that isn't a retail
    /// barcode, and one sent with no calories.
    static let greekYogurtSearch = """
        {"hits":[\
        {"code":"0036632078896","brands":["dannon"],"product_quantity":150.0,"product_quantity_unit":"g",\
        "serving_quantity":150.0,"serving_quantity_unit":"g","serving_size":"150g",\
        "nutriments":{"energy-kcal_100g":74.9,"fat_100g":2.0,"saturated-fat_100g":1.33,"carbohydrates_100g":9.33,\
        "sugars_100g":8.45,"proteins_100g":4.89,"fiber_100g":0.0,"salt_100g":5.5e-05,"sodium_100g":2.2e-05},\
        "product_name":"Greek Yogurt","product_name_en":"Greek Yogurt","_score":37.7},\
        {"code":"92008947000100500049","brands":["chobani"],"nutriments":{"energy-kcal_100g":73.3,"fat_100g":0.0,\
        "carbohydrates_100g":10.7,"proteins_100g":7.3},"product_name":"Greek yogurt","_score":37.7},\
        {"code":"9310653103609","brands":["xx:Chobani"],"product_quantity":907.0,"product_quantity_unit":"g",\
        "serving_quantity":153.0,"serving_quantity_unit":"g","serving_size":"153 g",\
        "nutriments":{"energy-kcal_100g":77.0,"fat_100g":1.0,"saturated-fat_100g":0.1,"carbohydrates_100g":10.0,\
        "sugars_100g":9.2,"proteins_100g":8.1},"product_name":"Greek Yogurt","_score":12.8},\
        {"code":"4770265214165","brands":["pieno žvaigždės"],"nutriments":{},"product_name":"Jogurtas","_score":12.4}\
        ],"aggregations":null,"facets":{},"charts":{},"page":1,"page_size":20,"page_count":73,"debug":null,\
        "took":16,"timed_out":false,"count":1452,"is_count_exact":true,"warnings":null}
        """

    static let emptySearch = """
        {"hits":[],"aggregations":null,"facets":{},"charts":{},"page":1,"page_size":20,"page_count":0,\
        "debug":null,"took":3,"timed_out":false,"count":0,"is_count_exact":true,"warnings":null}
        """

    static let notFound = """
        {"code":"0012345678905","errors":[{"field":{"id":"code","value":"0012345678905"},\
        "impact":{"id":"failure"},"message":{"id":"product_not_found"}}],\
        "result":{"id":"product_not_found","lc_name":"Product not found","name":"Product not found"},\
        "status":"failure","warnings":[]}
        """
}
