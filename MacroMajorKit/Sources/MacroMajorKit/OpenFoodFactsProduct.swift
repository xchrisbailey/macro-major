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
        let response: ProductResponse
        do {
            response = try JSONDecoder().decode(ProductResponse.self, from: data)
        } catch {
            throw OpenFoodFactsError.unexpectedResponse(statusCode: 200)
        }
        guard let product = response.product else { return .notFound(productName: nil) }
        return product.lookup(barcode: barcode)
    }

    /// Reads a 200 response from Search-a-licious, keeping the order and dropping hits the app
    /// can't log or keep: no calories, or a code that isn't a retail barcode.
    static func searchResults(from data: Data) throws -> [OpenFoodFactsProduct] {
        let response: SearchResponse
        do {
            response = try JSONDecoder().decode(SearchResponse.self, from: data)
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

// MARK: - The v3 response

/// Only the fields `OpenFoodFactsClient.productFields` asks for. Open Food Facts is
/// crowd-sourced: any field can be missing, and numbers sometimes arrive as strings.
private struct ProductResponse: Decodable {
    var product: Product?
}

/// Search-a-licious answers with the same product fields, as `hits`.
private struct SearchResponse: Decodable {
    var hits: [Product]
}

private struct Product: Decodable {
    var code: LenientString?
    var productName: LenientString?
    var productNameEnglish: LenientString?
    var brands: LenientString?
    var servingQuantity: LenientNumber?
    var servingQuantityUnit: LenientString?
    var productQuantity: LenientNumber?
    var productQuantityUnit: LenientString?
    var nutriments: [String: LenientNumber]?

    enum CodingKeys: String, CodingKey {
        case code
        case productName = "product_name"
        case productNameEnglish = "product_name_en"
        case brands
        case servingQuantity = "serving_quantity"
        case servingQuantityUnit = "serving_quantity_unit"
        case productQuantity = "product_quantity"
        case productQuantityUnit = "product_quantity_unit"
        case nutriments
    }

    func lookup(barcode: Barcode) -> OpenFoodFactsProduct.Lookup {
        let productName = [productNameEnglish, productName].lazy.compactMap { $0?.nonBlank }.first
        guard let productName, let nutrition else { return .notFound(productName: productName) }
        let serving = servingGrams.map { Measure(name: OpenFoodFactsProduct.servingName, grams: $0) }
        // A single-serve package is already offered as the serving.
        let package = Self.grams(productQuantity, unit: productQuantityUnit)
            .flatMap { $0 == serving?.grams ? nil : $0 }
            .map { Measure(name: OpenFoodFactsProduct.packageName, grams: $0) }
        return .found(OpenFoodFactsProduct(
            barcode: barcode,
            name: Self.name(productName, brand: brand),
            nutritionPer100Grams: nutrition,
            serving: serving,
            package: package
        ))
    }

    /// The first of a comma-separated brand list. Search-a-licious sends brands as tags, such
    /// as "dannon" or "xx:Chobani": the language prefix goes, and an all-lowercase tag is
    /// capitalised.
    private var brand: String? {
        guard var brand = brands?.nonBlank?.split(separator: ",").first?.trimmingCharacters(in: .whitespaces) else {
            return nil
        }
        if let colon = brand.firstIndex(of: ":"), brand.distance(from: brand.startIndex, to: colon) == 2 {
            brand = String(brand[brand.index(after: colon)...])
        }
        return brand == brand.lowercased() ? brand.capitalized : brand
    }

    private static func name(_ name: String, brand: String?) -> String {
        guard let brand, !brand.isEmpty, name.range(of: brand, options: [.caseInsensitive, .diacriticInsensitive]) == nil else {
            return name
        }
        return "\(name) (\(brand))"
    }

    private var servingGrams: Double? {
        Self.grams(servingQuantity, unit: servingQuantityUnit)
    }

    /// A quantity in grams, or millilitres taken as grams: Open Food Facts gives drinks' values
    /// per 100 ml, so a serving in ml scales them correctly.
    private static func grams(_ quantity: LenientNumber?, unit: LenientString?) -> Double? {
        guard let value = quantity?.value, value.isFinite, value > 0 else { return nil }
        switch unit?.nonBlank?.lowercased() {
        case nil, "g", "ml": return value
        default: return nil
        }
    }

    /// Per-100 g nutrition, or `nil` without calories. Sodium comes in grams (or as salt) and
    /// is kept in milligrams.
    private var nutrition: Nutrition? {
        let kilojoulesPerKilocalorie = 4.184
        guard let calories = per100Grams("energy-kcal")
            ?? per100Grams("energy-kj").map({ $0 / kilojoulesPerKilocalorie })
            ?? per100Grams("energy").map({ $0 / kilojoulesPerKilocalorie })
        else { return nil }
        let nutrition = Nutrition(
            macros: Macros(
                calories: calories,
                protein: per100Grams("proteins") ?? 0,
                carbs: per100Grams("carbohydrates") ?? 0,
                fat: per100Grams("fat") ?? 0
            ),
            fiber: per100Grams("fiber"),
            sugar: per100Grams("sugars"),
            sodium: per100Grams("sodium").map { $0 * 1000 } ?? per100Grams("salt").map { $0 / 2.5 * 1000 },
            saturatedFat: per100Grams("saturated-fat")
        )
        return nutrition.isValidAmount ? nutrition : nil
    }

    /// A nutriment per 100 g, worked out from the per-serving value when that's all there is.
    private func per100Grams(_ nutrient: String) -> Double? {
        if let value = nutriments?["\(nutrient)_100g"]?.value { return value }
        guard let perServing = nutriments?["\(nutrient)_serving"]?.value, let servingGrams else { return nil }
        return perServing * 100 / servingGrams
    }
}

/// A number that may be sent as a JSON number or a numeric string; anything else reads as `nil`
/// rather than failing the whole product.
private struct LenientNumber: Decodable {
    var value: Double?

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let number = try? container.decode(Double.self) {
            value = number
        } else if let text = try? container.decode(String.self) {
            value = Double(text.trimmingCharacters(in: .whitespaces))
        }
        if value?.isFinite == false { value = nil }
    }
}

/// Text that may arrive as a string or a list of strings.
private struct LenientString: Decodable {
    var value: String?

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            value = text
        } else if let list = try? container.decode([String].self) {
            value = list.joined(separator: ", ")
        }
    }

    var nonBlank: String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed : nil
    }
}
