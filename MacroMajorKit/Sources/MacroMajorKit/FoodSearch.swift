import GRDB

/// Search results in the order the app shows them: the user's Saved meals and history, then
/// Generic foods, then Branded foods.
public struct FoodSearchResults: Hashable, Sendable {
    public var savedMeals: [SavedMeal] = []
    public var history: [Food]
    public var genericFoods: [Food]
    public var brandedFoods: [Food] = []

    public static let empty = FoodSearchResults(history: [], genericFoods: [])

    public var isEmpty: Bool { savedMeals.isEmpty && foodGroups.isEmpty }

    /// The groups of Foods that found anything, in the order the app shows them.
    public var foodGroups: [FoodGroup] {
        FoodGroup.Kind.allCases.compactMap { kind in
            let foods = switch kind {
            case .history: history
            case .genericFoods: genericFoods
            case .brandedFoods: brandedFoods
            }
            return foods.isEmpty ? nil : FoodGroup(kind: kind, foods: foods)
        }
    }

    /// The top Food result, ignoring Saved meals.
    public var firstFood: Food? { foodGroups.first?.foods.first }

    /// One group of Foods in the results, such as the user's history or Generic foods.
    public struct FoodGroup: Hashable, Sendable, Identifiable {
        /// In the order the app shows them.
        public enum Kind: Int, CaseIterable, Hashable, Sendable {
            case history
            case genericFoods
            case brandedFoods
        }

        public let kind: Kind
        public let foods: [Food]

        public var id: Kind { kind }
    }
}

/// The one search box: the user's Saved meals and history first, then Generic foods, then
/// Branded foods. Works offline.
///
/// Within each group, by `MatchTier`: exact name matches, then names starting with the query,
/// then names containing every query word as a word prefix, whole words before word prefixes
/// and shorter names first. History also ranks Foods logged more often higher within each
/// tier.
public struct FoodSearch: Sendable {
    let logbook: Logbook
    let genericFoods: GenericFoodsDatabase?
    /// Whether Branded foods can be searched, and why not when they can't.
    public let brandedFoodsState: BrandedFoodsState

    /// The branded foods index searched after Generic foods, also used for barcode lookups;
    /// `nil` until it's on the phone.
    public var brandedFoods: BrandedFoodsIndex? { brandedFoodsState.index }

    /// `genericFoods` is `nil` when the bundled database couldn't be opened, and
    /// `brandedFoods` isn't `.available` until the index is on the phone; history still works.
    public init(logbook: Logbook, genericFoods: GenericFoodsDatabase?, brandedFoods: BrandedFoodsState) {
        self.logbook = logbook
        self.genericFoods = genericFoods
        self.brandedFoodsState = brandedFoods
    }

    public init(logbook: Logbook, genericFoods: GenericFoodsDatabase?, brandedFoods: BrandedFoodsIndex? = nil) {
        self.init(logbook: logbook, genericFoods: genericFoods, brandedFoods: brandedFoods.map { .available($0) } ?? .notDownloaded)
    }

    /// Whether Generic foods are searched; `false` when the bundled database couldn't be opened.
    public var isGenericFoodsAvailable: Bool { genericFoods != nil }

    /// Whether Branded foods are searched; `false` until the index is on the phone.
    public var isBrandedFoodsAvailable: Bool { brandedFoods != nil }

    public func results(for query: String, limit: Int = 25) async throws -> FoodSearchResults {
        let query = SearchText(query)
        guard !query.isEmpty else { return .empty }
        let savedMeals = try await savedMeals(matching: query, limit: limit)
        let history = try await history(matching: query, limit: limit)
        let inHistory = Set(history.map(\.reference))
        // Ask for extra so Foods already shown in history don't leave a group short.
        let generic = try await genericFoods?.search(query, limit: limit + inHistory.count) ?? []
        let branded = try await brandedFoods?.search(query, limit: limit + inHistory.count) ?? []
        return FoodSearchResults(
            savedMeals: savedMeals,
            history: history,
            genericFoods: Array(generic.filter { !inHistory.contains($0.reference) }.prefix(limit)),
            brandedFoods: Array(branded.filter { !inHistory.contains($0.reference) }.prefix(limit))
        )
    }

    /// Foods the user has logged plus their Custom foods, Recipes and kept Open Food Facts
    /// products, logged or not.
    private func history(matching query: SearchText, limit: Int) async throws -> [Food] {
        let (logged, userFoods, cachedProducts) = try await logbook.database.writer.read { db in
            let logged = try HistoryRow.fetchAll(db, sql: HistoryRow.sql)
            let customFoods = try Logbook.liveCustomFoods
                .including(all: StoredFoodRow.measures)
                .asRequest(of: StoredFoodInfo.self)
                .fetchAll(db)
                .map { try $0.customFood().food }
            let recipes = try Logbook.liveRecipesWithIngredients
                .fetchAll(db)
                .map { try $0.domainRecipe().food }
            let cachedProducts = try Logbook.cachedProducts
                .filter(Column("deletedAt") == nil)
                .including(all: StoredFoodRow.measures)
                .asRequest(of: StoredFoodInfo.self)
                .fetchAll(db)
                .map { try $0.openFoodFactsProduct().food }
            return (logged, customFoods + recipes, cachedProducts)
        }
        let currentUserFoods = Dictionary(uniqueKeysWithValues: userFoods.map { ($0.reference, $0) })
        let currentProducts = Dictionary(cachedProducts.map { ($0.reference, $0) }) { first, _ in first }

        var candidates: [HistoryCandidate] = []
        for row in logged {
            // Skip sources this version doesn't know (written by a newer app version).
            guard let reference = row.reference else { continue }
            if reference.source.isUserMade {
                // Custom foods and Recipes are found by their current name; a deleted one
                // leaves search while its Log entries still show what was eaten.
                guard let food = currentUserFoods[reference] else { continue }
                candidates.append(HistoryCandidate(name: food.name, uses: row.uses, match: .current(food)))
            } else if let product = currentProducts[reference] {
                // The cached product keeps its serving and package Measures.
                candidates.append(HistoryCandidate(name: product.name, uses: row.uses, match: .current(product)))
            } else {
                candidates.append(HistoryCandidate(name: row.name, uses: row.uses, match: .logged(row)))
            }
        }
        let loggedReferences = Set(logged.compactMap(\.reference))
        // Products kept from a scan or a Saved meal are found even if never logged.
        for food in userFoods + currentProducts.values where !loggedReferences.contains(food.reference) {
            candidates.append(HistoryCandidate(name: food.name, uses: 0, match: .current(food)))
        }

        let ranked = candidates
            .compactMap { candidate -> (tier: MatchTier, candidate: HistoryCandidate)? in
                MatchTier(query: query, name: SearchText(candidate.name)).map { ($0, candidate) }
            }
            .sorted {
                ($0.tier, -$0.candidate.uses, $0.candidate.name.count, $0.candidate.name)
                    < ($1.tier, -$1.candidate.uses, $1.candidate.name.count, $1.candidate.name)
            }
            .prefix(limit)
            .map(\.candidate)

        // Prefer the Food as it is now, so logging again picks up revised data; fall back to
        // what the last Log entry kept when the Food is no longer available.
        let genericIDs = ranked.compactMap(\.genericID)
        let currentGeneric = try await genericFoods?.foods(withIDs: genericIDs) ?? [:]
        let currentBranded = try await brandedFoods?.foods(for: ranked.compactMap(\.loggedReference)) ?? [:]
        var seen: Set<FoodReference> = []
        return ranked.compactMap { candidate -> Food? in
            switch candidate.match {
            case .current(let food): food
            case .logged(let row):
                row.genericID.flatMap { currentGeneric[$0] }
                    ?? row.reference.flatMap { currentBranded[$0] }
                    ?? row.lastLoggedFood
            }
        }
        // Two package sizes logged before a refresh folded them into one Food show once.
        .filter { seen.insert($0.reference).inserted }
    }
}

private extension FoodSource {
    /// Kept in the user database, where edits and deletes apply to search straight away.
    var isUserMade: Bool { self == .custom || self == .recipe }
}

/// One Food in the history group, before ranking.
private struct HistoryCandidate {
    enum Match {
        /// A Food from the user database, as it is now.
        case current(Food)
        /// A Food known from the Log entries made with it.
        case logged(HistoryRow)
    }

    var name: String
    var uses: Int
    var match: Match

    var genericID: Int64? {
        if case .logged(let row) = match { row.genericID } else { nil }
    }

    var loggedReference: FoodReference? {
        if case .logged(let row) = match { row.reference } else { nil }
    }
}

/// Each Food the user has logged, with how often and the values from its latest Log entry.
private struct HistoryRow: Decodable, FetchableRecord {
    // SQLite takes bare columns from the row holding MAX(loggedAt): the latest Log entry.
    static let sql = """
        SELECT foodSource, foodIdentifier, name, portionKind, portionAmount, portionMeasureName, portionMeasureGrams,
               calories, protein, carbs, fat, fiber, sugar, sodium, saturatedFat,
               COUNT(*) AS uses, MAX(loggedAt) AS lastLoggedAt
        FROM \(LogEntryRow.databaseTableName)
        WHERE foodSource IS NOT NULL AND foodIdentifier IS NOT NULL AND name IS NOT NULL
        GROUP BY foodSource, foodIdentifier
        """

    var foodSource: String
    var foodIdentifier: String
    var name: String
    var portionKind: String?
    var portionAmount: Double?
    var portionMeasureName: String?
    var portionMeasureGrams: Double?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double?
    var sugar: Double?
    var sodium: Double?
    var saturatedFat: Double?
    var uses: Int

    /// `nil` for a source this version of the app doesn't know.
    var reference: FoodReference? {
        FoodSource(rawValue: foodSource).map { FoodReference(source: $0, identifier: foodIdentifier) }
    }

    var genericID: Int64? {
        reference?.source == .generic ? Int64(foodIdentifier) : nil
    }

    private var measure: Measure? {
        guard let portionMeasureName, let portionMeasureGrams else { return nil }
        return Measure(name: portionMeasureName, grams: portionMeasureGrams)
    }

    /// The Food rebuilt from the latest Log entry's kept nutrition and Portion, with the
    /// Measure it was logged in, if any.
    var lastLoggedFood: Food? {
        guard let reference,
              let portionKind, let portionAmount,
              let portion = PortionColumns(kind: portionKind, amount: portionAmount, measure: measure).portion,
              portion.isValidAmount
        else { return nil }
        let nutrition = Nutrition(
            macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
            fiber: fiber,
            sugar: sugar,
            sodium: sodium,
            saturatedFat: saturatedFat
        )
        return Food(
            reference: reference,
            name: name,
            nutritionPer100Grams: nutrition.scaled(by: 100 / portion.grams),
            measures: measure.map { [$0] } ?? []
        )
    }
}
