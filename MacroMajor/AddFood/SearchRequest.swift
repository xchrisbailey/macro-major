/// What the search sheet's task searches for; a new generation repeats the same text.
struct SearchRequest: Equatable {
    var query: String
    var generation: Int
}
