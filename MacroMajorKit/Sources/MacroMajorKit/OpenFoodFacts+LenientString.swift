import Foundation

extension OpenFoodFacts {
    /// Text that may arrive as a string or a list of strings.
    struct LenientString: Decodable {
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
}
