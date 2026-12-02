import Foundation
import MacroMajorKit

/// Turns USDA Branded Foods label text into readable names and Measures. Most records come
/// from label scans in all caps ("SALTINE CRACKERS, SALTINE"), often with the brand in front
/// or the package size on the end.
enum BrandedFoodText {
    /// The brand to show: the brand name, else the owner without its company suffix.
    static func brand(name: String, owner: String) -> String? {
        let name = collapsingSpaces(name)
        if !name.isEmpty { return normalCased(name) }
        var owner = collapsingSpaces(owner)
            // GDSN owners sometimes carry their company prefix: "The Coca-Cola Company-0049000000016".
            .replacing(/-\d+$/, with: "")
        while let match = owner.firstMatch(of: companySuffix) {
            owner = String(owner[..<match.range.lowerBound])
        }
        owner = owner.replacing(/^(?i)the\s+/, with: "")
        return owner.isEmpty ? nil : normalCased(owner)
    }

    /// The product's name without its brand in front, its package size or a repeated flavour
    /// on the end, in normal case: "KEY FOOD, CIDER VINEGAR" → "Cider Vinegar".
    static func productName(_ description: String, brand: String?) -> String {
        var name = collapsingSpaces(description)
        while let match = name.firstMatch(of: packageSize), match.range.lowerBound > name.startIndex {
            name = String(name[..<match.range.lowerBound])
        }
        var parts = name.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if parts.count > 1, let brand, SearchText(parts[0]) == SearchText(brand) {
            parts.removeFirst()
        }
        // LI records often repeat the flavour: "FETA CRUMBLED CHEESE, FETA".
        while parts.count > 1 {
            let earlier = Set(parts.dropLast().flatMap { SearchText($0).words })
            guard SearchText(parts[parts.count - 1]).words.allSatisfy(earlier.contains) else { break }
            parts.removeLast()
        }
        return normalCased(parts.isEmpty ? name : parts.joined(separator: ", "))
    }

    /// The name shown and searched: the product with its brand, unless the name already has it.
    static func displayName(product: String, brand: String?) -> String {
        guard let brand else { return product }
        let brandWords = SearchText(brand).words
        let productWords = SearchText(product).words
        let hasBrand = !brandWords.isEmpty && productWords.indices.contains { start in
            productWords[start...].starts(with: brandWords)
        }
        return hasBrand ? product : "\(product) (\(brand))"
    }

    /// The label's serving as a Measure, such as "serving, 2 Tbsp" weighing 32 g, or `nil`
    /// when the serving isn't given by weight or volume. Millilitres count as grams, since
    /// USDA gives drinks per 100 ml.
    static func serving(size: String, unit: String, household: String) -> Measure? {
        guard let grams = Double(size), grams > 0, grams <= 5000,
              ["g", "gm", "grm", "ml", "mlt"].contains(unit.trimmingCharacters(in: .whitespaces).lowercased())
        else { return nil }
        // USDA stores weights as 32-bit floats, so 0.6 g arrives as 0.60000002384.
        return Measure(name: servingName(household), grams: (grams * 100).rounded() / 100)
    }

    /// "serving" plus the label's household serving when it's a short count of something:
    /// "1 ONZ" → "serving, 1 oz"; "1 bar (48g)" → "serving, 1 bar" (the weight shows beside
    /// the Measure anyway).
    private static func servingName(_ household: String) -> String {
        var text = collapsingSpaces(
            String(household.prefix { $0 != "," }).replacing(/\([^)]*\d[^)]*\)/, with: "")
        )
        if !text.contains(where: \.isLowercase) { text = text.lowercased() }
        text = text
            .replacing(/(?i)\bonz\b/, with: "oz")
            .replacing(/(?i)\boza\b/, with: "fl oz")
            .replacing(/(?i)\bgrm\b/, with: "g")
            .replacing(/(?i)\bmlt\b/, with: "ml")
            .replacing(/(?i)\blbr\b/, with: "lb")
        guard let first = text.first, first.isNumber || first == ".", text.count <= 24 else { return "serving" }
        return "serving, \(text)"
    }

    /// Title case for text with no lowercase letters; mixed-case text was typed with care, so
    /// it's left alone. Small joining words stay lowercase, and words with digits ("12oz",
    /// "2%") are just lowercased.
    static func normalCased(_ text: String) -> String {
        guard !text.contains(where: \.isLowercase) else { return text }
        return text.lowercased()
            .split(separator: " ")
            .enumerated()
            .map { index, word in
                if index > 0, smallWords.contains(String(word)) { return String(word) }
                if word.contains(where: \.isNumber) { return String(word) }
                var result = ""
                var capitalizeNext = true
                for character in word {
                    result += capitalizeNext ? character.uppercased() : String(character)
                    capitalizeNext = wordStarts.contains(character)
                }
                return result
            }
            .joined(separator: " ")
    }

    private static func collapsingSpaces(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static let smallWords: Set = ["a", "an", "and", "as", "at", "by", "for", "in", "of", "on", "or", "the", "to", "with"]
    /// Characters after which a new word starts inside one written without spaces: "H-E-B", "B&G".
    private static let wordStarts: Set<Character> = ["-", "/", "(", "&", "\"", "."]

    // Computed rather than stored: `Regex` isn't `Sendable`, so a shared static would have to
    // opt out of concurrency checking. The literals are parsed at compile time.
    private static var companySuffix: Regex<Substring> {
        /(?i)[,\s]+(?:inc|incorporated|llc|l\.l\.c|ltd|limited|co|company|corp|corporation|plc)\.?$/
    }

    /// A package size at the end of a name: "…, 40 OZ", "… 1 GAL", "…, 26 COUNT".
    private static var packageSize: Regex<Substring> {
        /(?i)(?:,\s*|\s+)\d+(?:\.\d+)?\s*(?:fl\.?\s*oz|oz|ounces?|lbs?|g|gm|grams?|kg|ml|l|ltr|liters?|litres?|gal|gallons?|qt|pt|ct|count|pk|pack|pcs?|pieces?)\.?$/
    }
}
