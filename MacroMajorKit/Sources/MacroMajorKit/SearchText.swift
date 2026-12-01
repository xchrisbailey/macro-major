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
///
/// Exact names, then names starting with the query, then names merely containing every query
/// word as a word prefix. Within the last two, names where the query's words are whole words
/// come first, so "egg" ranks "Egg, whole" above "Eggnog".
package enum MatchTier: Int, Comparable, Sendable {
    case exact = 0
    case wholeWordPrefix = 1
    case prefix = 2
    case wholeWordOther = 3
    case other = 4

    /// `nil` when some query word doesn't start any word of the name.
    package init?(query: SearchText, name: SearchText) {
        guard !query.isEmpty,
              query.words.allSatisfy({ word in name.words.contains { $0.hasPrefix(word) } })
        else { return nil }
        if name.normalized == query.normalized {
            self = .exact
        } else if name.normalized.hasPrefix(query.normalized + " ") {
            self = .wholeWordPrefix
        } else if name.normalized.hasPrefix(query.normalized) {
            self = .prefix
        } else if query.words.allSatisfy(name.words.contains) {
            self = .wholeWordOther
        } else {
            self = .other
        }
    }

    /// The same tiers as an SQL expression over `column`, a column of `SearchText.normalized`
    /// names, for ranking inside the food databases. Query words are letters and digits only,
    /// so they can't carry LIKE wildcards.
    package static func sql(rankingColumn column: String, query: SearchText) -> (sql: String, arguments: [String]) {
        let normalized = query.normalized
        let wholeWords = query.words.map { _ in "(' ' || \(column) || ' ') LIKE ?" }.joined(separator: " AND ")
        let sql = """
            CASE
                WHEN \(column) = ? THEN \(exact.rawValue)
                WHEN \(column) LIKE ? THEN \(wholeWordPrefix.rawValue)
                WHEN \(column) LIKE ? THEN \(prefix.rawValue)
                WHEN \(wholeWords) THEN \(wholeWordOther.rawValue)
                ELSE \(other.rawValue)
            END
            """
        return (sql, [normalized, normalized + " %", normalized + "%"] + query.words.map { "% \($0) %" })
    }

    package static func < (lhs: MatchTier, rhs: MatchTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
