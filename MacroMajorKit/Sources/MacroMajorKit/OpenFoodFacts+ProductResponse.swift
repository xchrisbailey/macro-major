extension OpenFoodFacts {
    /// Only the fields `OpenFoodFactsClient.productFields` asks for. Open Food Facts is
    /// crowd-sourced: any field can be missing, and numbers sometimes arrive as strings.
    struct ProductResponse: Decodable {
        var product: Product?
    }
}
