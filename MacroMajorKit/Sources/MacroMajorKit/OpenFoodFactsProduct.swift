import Foundation

/// An Open Food Facts product as the app keeps it: per-100 g nutrition plus the label's
/// serving and the package size where Open Food Facts knows them.
struct OpenFoodFactsProduct: Hashable, Sendable {
    /// What a product lookup can find.
    enum Lookup: Hashable, Sendable {
        case found(OpenFoodFactsProduct)
        /// Open Food Facts doesn't know the barcode, or knows the product but not its calories.
        case notFound(productName: String?)
    }

    var barcode: Barcode
    /// The product name with its brand, such as "Nutella (Ferrero)".
    var name: String
    var nutritionPer100Grams: Nutrition
    var serving: Measure?
    var package: Measure?

    // Stored in the user database as Measure names; never rename them.
    static let servingName = "serving"
    static let packageName = "package"

    var food: Food {
        Food(
            reference: FoodReference(source: .openFoodFacts, identifier: barcode.digits),
            name: name,
            nutritionPer100Grams: nutritionPer100Grams,
            measures: [serving, package].compactMap(\.self)
        )
    }

    /// Reads a 200 response from the v3 product API.
    static func lookup(from data: Data, barcode: Barcode) throws -> Lookup {
        let response: OpenFoodFacts.ProductResponse
        do {
            response = try JSONDecoder().decode(OpenFoodFacts.ProductResponse.self, from: data)
        } catch {
            throw OpenFoodFactsError.unexpectedResponse(statusCode: 200)
        }
        guard let product = response.product else { return .notFound(productName: nil) }
        return product.lookup(barcode: barcode)
    }

    /// Reads a 200 response from Search-a-licious, keeping the order and dropping hits the app
    /// can't log or keep: no calories, or a code that isn't a retail barcode.
    static func searchResults(from data: Data) throws -> [OpenFoodFactsProduct] {
        let response: OpenFoodFacts.SearchResponse
        do {
            response = try JSONDecoder().decode(OpenFoodFacts.SearchResponse.self, from: data)
        } catch {
            throw OpenFoodFactsError.unexpectedResponse(statusCode: 200)
        }
        var seen = Set<Barcode>()
        return response.hits.compactMap { hit in
            guard let barcode = hit.code?.nonBlank.flatMap(Barcode.init), seen.insert(barcode).inserted,
                  case .found(let product) = hit.lookup(barcode: barcode)
            else { return nil }
            return product
        }
    }
}
