import GRDB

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
