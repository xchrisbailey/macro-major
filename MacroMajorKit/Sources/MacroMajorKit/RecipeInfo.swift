import Foundation
import GRDB

/// A Recipe row with its ingredients.
struct RecipeInfo: Decodable, FetchableRecord {
    var recipe: RecipeRow
    var ingredients: [RecipeIngredientRow]

    func domainRecipe() throws -> Recipe {
        try recipe.recipe(ingredients: ingredients)
    }
}
