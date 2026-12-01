extension FoodSearch {
    /// Saved meals whose names match, ranked like Foods: exact, then prefix, then other
    /// matches, shorter names first.
    func savedMeals(matching query: SearchText, limit: Int) async throws -> [SavedMeal] {
        let savedMeals = try await logbook.database.writer.read { db in try SavedMealRow.savedMeals(in: db) }
        return savedMeals
            .compactMap { savedMeal -> (tier: MatchTier, savedMeal: SavedMeal)? in
                MatchTier(query: query, name: SearchText(savedMeal.name)).map { ($0, savedMeal) }
            }
            .sorted { ($0.tier, $0.savedMeal.name.count, $0.savedMeal.name) < ($1.tier, $1.savedMeal.name.count, $1.savedMeal.name) }
            .prefix(limit)
            .map(\.savedMeal)
    }
}
