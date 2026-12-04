import Foundation

/// Text log: turns a sentence into proposed Log entries using the same search as the search
/// box. Nothing is logged until the user confirms (`Logbook.log(_:on:)`).
public struct TextLog: Sendable {
    let parser: any TextLogParser
    public let search: FoodSearch

    public init(parser: any TextLogParser, search: FoodSearch) {
        self.parser = parser
        self.search = search
    }

    /// One proposed entry per item the parser found, in `meal` unless the item named its own.
    public func proposal(for text: String, meal: Meal) async throws -> [ProposedLogEntry] {
        var proposal: [ProposedLogEntry] = []
        for item in try await parser.items(in: text) {
            try await proposal.append(ProposedLogEntry(item: item, food: bestMatch(for: item), meal: item.meal ?? meal))
        }
        return proposal
    }

    /// The best Food for the item, or `nil` rather than a guess. Tries the name with its
    /// preparation ("broccoli steamed"), then the name alone, and uses the first that finds
    /// anything.
    private func bestMatch(for item: TextLogItem) async throws -> Food? {
        let name = SearchText(item.name).words
        // The model sometimes repeats the name as the preparation; only new words narrow.
        let preparation = SearchText(item.preparation).words.filter { !name.contains($0) }
        for words in [name + preparation, name] where !words.isEmpty {
            if let food = try await bestMatch(for: item, words: words) { return food }
            if preparation.isEmpty { break }
        }
        return nil
    }

    /// Searches both as written and without plural endings ("eggs" finds "Egg, whole"), then
    /// ranks: names containing every word whole, match quality, fewest words beyond the item's,
    /// and only then Foods whose Measures can count the item as written, so a closer name
    /// ("Blueberries, raw") is never traded for a different food ("Blueberries, dried") just
    /// because it has a cup Measure. What's left of a tie goes by result group: the user's
    /// history, then Generic foods, then Branded foods.
    private func bestMatch(for item: TextLogItem, words: [String]) async throws -> Food? {
        let singular = SearchText(words: words.map(\.singular))
        var candidates: [(food: Food, group: Int)] = []
        var seen: Set<FoodReference> = []
        for query in [SearchText(words: words), singular] {
            let results = try await search.results(for: query.normalized, limit: 10)
            for group in results.foodGroups {
                for food in group.foods where seen.insert(food.reference).inserted {
                    candidates.append((food, group.kind.rawValue))
                }
            }
        }
        let ranked = candidates.enumerated().compactMap { position, candidate -> (key: [Int], food: Food)? in
            let name = SearchText(candidate.food.name).words.map(\.singular)
            guard let tier = MatchTier(query: singular, name: SearchText(words: name)) else { return nil }
            let hasWholeWords = singular.words.allSatisfy(name.contains)
            let extraWords = name.count { !singular.words.contains($0) }
            let canCount = Self.portion(for: item, of: candidate.food) != nil
            let key = [hasWholeWords ? 0 : 1, tier.rawValue, extraWords, canCount ? 0 : 1, candidate.group, position]
            return (key, candidate.food)
        }
        return ranked.min { $0.key.lexicographicallyPrecedes($1.key) }?.food
    }

    /// The item's quantity and unit as a Portion of `food`: weights become grams or ounces,
    /// anything else must name one of the Food's Measures. `nil` when it can't be resolved
    /// without guessing, such as "2 slices" of a Food with no slice Measure.
    static func portion(for item: TextLogItem, of food: Food) -> Portion? {
        let quantity = item.quantity.isFinite && item.quantity > 0 ? item.quantity : 1
        let unit = SearchText(item.unit).words.map(\.singular)
        switch unit {
        case ["g"], ["gram"], ["gr"]:
            return .grams(quantity)
        case ["kg"], ["kilogram"]:
            return .grams(quantity * 1000)
        case ["oz"], ["ounce"]:
            return .ounces(quantity)
        case ["lb"], ["lbs"], ["pound"]:
            return .ounces(quantity * 16)
        default:
            break
        }

        let measures = food.measures.filter { $0.name.caseInsensitiveCompare("oz") != .orderedSame }
        // "2 bananas" may use any of the Food's size or each Measures, never a cup or a spoon,
        // preferring a medium one; a named unit must match the Measure's unit.
        let wanted: [String]
        if unit.isEmpty || unit.allSatisfy(countWords.contains) {
            wanted = sizeWords
        } else {
            wanted = [unitSynonyms[unit.joined(separator: " "), default: unit.joined(separator: " ")]]
        }
        let candidates = measures.compactMap { measure -> (preference: Int, measure: Measure)? in
            // USDA sometimes leads with the count it weighed ("1 medium (7" long)").
            guard let unitWord = SearchText(measure.name).words.first(where: { !$0.allSatisfy(\.isNumber) }),
                  let preference = wanted.firstIndex(of: unitWord.singular)
            else { return nil }
            return (preference, measure)
        }
        let preparation = Set(SearchText(item.preparation).words)
        let top = candidates.map(\.preference).min()
        let best = candidates.filter { $0.preference == top }.map(\.measure)
        let measure = best.first { !preparation.isDisjoint(with: SearchText($0.name).words) } ?? best.first
        return measure.map { .measure($0, count: quantity) }
    }

    /// Units that mean "this many of them".
    private static let countWords: Set<String> = ["piece", "whole", "each", "item", "x", "count"]

    /// Measures that count whole things, most likely first for a count with no size.
    private static let sizeWords = ["medium", "whole", "each", "piece", "item", "fruit", "serving", "large", "small"]

    private static let unitSynonyms: [String: String] = [
        "tbsp": "tablespoon", "tbs": "tablespoon", "tbl": "tablespoon",
        "tsp": "teaspoon",
        "c": "cup",
    ]
}

extension Logbook {
    /// Logs every entry of a confirmed Text log proposal into its own Meal on `day`, all or
    /// nothing. Each keeps its Food's nutrition, like any other Log entry (ADR 0003).
    @discardableResult
    public func log(_ proposal: [ProposedLogEntry], on day: Day) throws -> [LogEntry] {
        let loggedAt = now()
        let entries = try proposal.map { proposed in
            guard let food = proposed.food, let portion = proposed.portion, let nutrition = proposed.nutrition else {
                throw TextLogError.entryNotReady
            }
            return LogEntry(
                id: UUID(),
                day: day,
                meal: proposed.meal,
                food: food.reference,
                portion: portion,
                name: food.name,
                nutrition: nutrition,
                loggedAt: loggedAt
            )
        }
        try database.writer.write { db in
            for entry in entries {
                try LogEntryRow(entry).insert(db)
            }
            // An Open Food Facts product picked from "Search more" is kept, as logging it
            // any other way would.
            for food in proposal.compactMap(\.food) {
                try Self.keepOpenFoodFactsProduct(food, at: loggedAt, in: db)
            }
        }
        return entries
    }
}

private extension String {
    /// A rough English singular for matching ("bananas" → "banana", "slices" → "slice"). Search
    /// matches word prefixes, so a stem that's slightly off still finds the plural name.
    var singular: String {
        guard count > 3, hasSuffix("s"), !hasSuffix("ss") else { return self }
        return String(dropLast())
    }
}
