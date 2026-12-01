import Foundation

/// Food names and queries reduced to the words search compares: lowercase, without
/// diacritics, split on anything that isn't a letter or digit. It mirrors FTS5's
/// `unicode61 remove_diacritics 2` tokenizer, so a word found by the full-text index ranks the
/// same way here.
package struct SearchText: Hashable, Sendable {
    package let words: [String]

    package init(_ text: String) {
        words = text
            .lowercased()
            .folding(options: .diacriticInsensitive, locale: nil)
            .split { !($0.isLetter || $0.isNumber) }
            .map(String.init)
    }

    /// Words that are already lowercased and folded, such as another SearchText's.
    package init(words: [String]) {
        self.words = words
    }

    /// The words joined by single spaces; what's stored for ranking in the food databases.
    package var normalized: String { words.joined(separator: " ") }

    package var isEmpty: Bool { words.isEmpty }
}

/// How well a Food's name matches a query. Lower ranks sort first.
package enum MatchTier: Int, Comparable, Sendable {
    case exact = 0
    case prefix = 1
    case other = 2

    /// `nil` when some query word doesn't start any word of the name.
    package init?(query: SearchText, name: SearchText) {
        guard !query.isEmpty,
              query.words.allSatisfy({ word in name.words.contains { $0.hasPrefix(word) } })
        else { return nil }
        if name.normalized == query.normalized {
            self = .exact
        } else if name.normalized.hasPrefix(query.normalized) {
            self = .prefix
        } else {
            self = .other
        }
    }

    package static func < (lhs: MatchTier, rhs: MatchTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
