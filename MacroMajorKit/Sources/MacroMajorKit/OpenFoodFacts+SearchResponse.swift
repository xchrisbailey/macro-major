extension OpenFoodFacts {
    /// Search-a-licious answers with the same product fields, as `hits`.
    struct SearchResponse: Decodable {
        var hits: [Product]
    }
}
