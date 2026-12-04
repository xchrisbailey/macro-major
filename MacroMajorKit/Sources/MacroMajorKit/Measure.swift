/// A named household unit a Food can be logged in, with the weight of one of it.
public struct Measure: Hashable, Sendable {
    /// The unit without a count, such as "cup, chopped" or "slice".
    public var name: String
    public var grams: Double

    public init(name: String, grams: Double) {
        self.name = name
        self.grams = grams
    }
}
