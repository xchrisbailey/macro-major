import Foundation

extension OpenFoodFacts {
    /// A number that may be sent as a JSON number or a numeric string; anything else reads as `nil`
    /// rather than failing the whole product.
    struct LenientNumber: Decodable {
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
}
