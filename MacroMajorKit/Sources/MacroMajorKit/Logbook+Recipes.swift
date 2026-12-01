import Foundation
import GRDB

extension Logbook {
    /// Saves a new Recipe. Its name is trimmed.
    @discardableResult
    public func createRecipe(_ recipe: Recipe) throws -> Recipe {
        let recipe = try recipe.validated()
        let now = now()
        try database.writer.write { db in
            try RecipeRow(recipe, createdAt: now, updatedAt: now).insert(db)
            try Self.insertIngredients(of: recipe, in: db)
        }
        return recipe
    }

    /// Replaces a Recipe's name, ingredients and yield. Log entries already made from it keep
    /// the nutrition they had (ADR 0003); only new ones use the edit.
    @discardableResult
    public func updateRecipe(_ recipe: Recipe) throws -> Recipe {
        let recipe = try recipe.validated()
        let now = now()
        try database.writer.write { db in
            guard let existing = try Self.liveRecipes.filter(Self.recipeID(recipe.id)).fetchOne(db) else {
                throw RecipeError.notFound
            }
            try RecipeRow(recipe, createdAt: existing.createdAt, updatedAt: now).update(db)
            try RecipeIngredientRow.filter(Column("recipeId") == recipe.id.uuidString.lowercased()).deleteAll(db)
            try Self.insertIngredients(of: recipe, in: db)
        }
        return recipe
    }

    /// Removes a Recipe from search. Log entries made from it still show what was eaten.
    public func deleteRecipe(id: UUID) throws {
        let now = now()
        try database.writer.write { db in
            guard var row = try Self.liveRecipes.filter(Self.recipeID(id)).fetchOne(db) else {
                throw RecipeError.notFound
            }
            row.deletedAt = now
            row.updatedAt = now
            try row.update(db)
        }
    }

    /// The Recipe with `id`, or `nil` if there isn't one or it was deleted.
    public func recipe(id: UUID) throws -> Recipe? {
        try database.writer.read { db in
            try Self.liveRecipesWithIngredients
                .filter(Self.recipeID(id))
                .fetchOne(db)?
                .domainRecipe()
        }
    }

    /// The Recipe a Food from search or the log refers to, for editing it.
    public func recipe(for reference: FoodReference) throws -> Recipe? {
        guard reference.source == .recipe, let id = UUID(uuidString: reference.identifier) else { return nil }
        return try recipe(id: id)
    }

    /// Recipes the user hasn't deleted.
    static var liveRecipes: QueryInterfaceRequest<RecipeRow> {
        RecipeRow.filter(Column("deletedAt") == nil)
    }

    static var liveRecipesWithIngredients: QueryInterfaceRequest<RecipeInfo> {
        liveRecipes
            .including(all: RecipeRow.ingredients)
            .asRequest(of: RecipeInfo.self)
    }

    /// UUIDs are stored as lowercase text; GRDB's default UUID value is a blob, so compare
    /// against the text explicitly.
    private static func recipeID(_ id: UUID) -> SQLExpression {
        Column("id") == id.uuidString.lowercased()
    }

    private static func insertIngredients(of recipe: Recipe, in db: Database) throws {
        for (position, ingredient) in recipe.ingredients.enumerated() {
            try RecipeIngredientRow(ingredient, recipeId: recipe.id, position: position).insert(db)
        }
    }
}
