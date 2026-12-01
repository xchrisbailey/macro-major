import Foundation
import MacroMajorKit
import Testing

struct RecipeTests {
    let logbook: Logbook

    init() throws {
        logbook = try .fixture(now: "2026-12-01T12:00:00-05:00")
    }

    /// 100 g of oats: 380 kcal, 13 g protein, 68 g carbs, 7 g fat, 10 g fiber.
    private let oats = Food(
        reference: FoodReference(source: .generic, identifier: "1"),
        name: "Oats",
        nutritionPer100Grams: Nutrition(macros: Macros(calories: 380, protein: 13, carbs: 68, fat: 7), fiber: 10),
        measures: [Measure(name: "cup", grams: 80)]
    )

    /// 100 g of milk: 60 kcal, 3 g protein, 5 g carbs, 3 g fat, fiber unknown.
    private let milk = Food(
        reference: FoodReference(source: .generic, identifier: "2"),
        name: "Milk",
        nutritionPer100Grams: Nutrition(macros: Macros(calories: 60, protein: 3, carbs: 5, fat: 3))
    )

    /// 2 cups of oats (160 g: 608 kcal) and 500 g of milk (300 kcal): 908 kcal in 660 g.
    private func porridge(yield: RecipeYield) -> Recipe {
        Recipe(
            name: "Porridge",
            ingredients: [
                RecipeIngredient(food: oats, portion: .measure(Measure(name: "cup", grams: 80), count: 2)),
                RecipeIngredient(food: milk, portion: .grams(500)),
            ],
            yield: yield
        )
    }

    @Test func aRecipeMadeIntoServingsLogsOneServingAsItsShareOfTheIngredients() throws {
        let recipe = try logbook.createRecipe(porridge(yield: .servings(4)))
        let serving = try #require(recipe.food.measures.first)

        let entry = try logbook.log(recipe.food, portion: .measure(serving, count: 1), to: .breakfast, on: logbook.today)

        #expect(entry.nutrition.macros.calories.isClose(to: 227))
        #expect(entry.nutrition.macros.protein.isClose(to: 8.95))
        #expect(entry.nutrition.macros.carbs.isClose(to: 33.45))
        #expect(entry.nutrition.macros.fat.isClose(to: 6.55))
        #expect(entry.food == FoodReference(source: .recipe, identifier: recipe.id.uuidString.lowercased()))
        #expect(entry.name == "Porridge")
    }

    @Test func aWeighedRecipeLogsGramsOfTheCookedDish() throws {
        // Cooked down from 660 g of ingredients to 454 g.
        let recipe = try logbook.createRecipe(porridge(yield: .cookedWeight(grams: 454)))

        let entry = try logbook.log(recipe.food, portion: .grams(227), to: .breakfast, on: logbook.today)

        #expect(recipe.food.measures.isEmpty)
        #expect(recipe.food.portionUnits == [.grams, .ounces])
        #expect(entry.nutrition.macros.calories.isClose(to: 454))
        #expect(entry.nutrition.macros.protein.isClose(to: 17.9))
        #expect(entry.nutrition.fiber?.isClose(to: 8) == true)
    }

    @Test func aRecipeMadeIntoServingsCanAlsoBeLoggedByWeight() throws {
        // Without a cooked weight, grams count the ingredients' own weight: 660 g for 908 kcal.
        let recipe = try logbook.createRecipe(porridge(yield: .servings(4)))

        let entry = try logbook.log(recipe.food, portion: .grams(330), to: .breakfast, on: logbook.today)

        #expect(recipe.food.measures == [Measure(name: "serving", grams: 165)])
        #expect(entry.nutrition.macros.calories.isClose(to: 454))
    }

    @Test(arguments: [RecipeYield.servings(4), .cookedWeight(grams: 454)])
    func aRecipeReadsBackAsSavedAfterReopening(yield: RecipeYield) throws {
        let directory = URL.temporaryDirectory.appending(path: "MacroMajorKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "user.sqlite")
        let clock = TestClock("2026-12-01T12:00:00-05:00")

        let created = try Logbook.fixture(clock: clock, database: .open(at: url)).createRecipe(porridge(yield: yield))

        let reopened = try Logbook.fixture(clock: clock, database: .open(at: url))
        #expect(try reopened.recipe(id: created.id) == created)
        #expect(try reopened.recipe(for: created.reference) == created)
        #expect(created.ingredients.map(\.name) == ["Oats", "Milk"])
    }

    @Test func editingARecipeLeavesItsLogEntriesUnchanged() throws {
        let recipe = try logbook.createRecipe(porridge(yield: .servings(4)))
        let serving = try #require(recipe.food.measures.first)
        let before = try logbook.log(recipe.food, portion: .measure(serving, count: 1), to: .breakfast, on: logbook.today)

        var edited = recipe
        edited.name = "Porridge, water"
        edited.ingredients.removeLast()
        edited.yield = .servings(2)
        try logbook.updateRecipe(edited)

        let entries = try logbook.summary(for: logbook.today).entries(in: .breakfast)
        #expect(entries == [before])
        #expect(entries.first?.name == "Porridge")
        #expect(entries.first?.nutrition.macros.calories.isClose(to: 227) == true)
        #expect(try logbook.recipe(id: recipe.id) == edited)
        let newServing = try #require(edited.food.measures.first)
        let after = try logbook.log(edited.food, portion: .measure(newServing, count: 1), to: .breakfast, on: logbook.today)
        #expect(after.nutrition.macros.calories.isClose(to: 304))
    }

    @Test func aRecipeStaysWholeWhenAnIngredientCustomFoodIsDeleted() throws {
        let whey = try logbook.createCustomFood(CustomFood(
            name: "Whey",
            basis: .serving(Measure(name: "scoop", grams: 30)),
            nutrition: Nutrition(macros: Macros(calories: 120, protein: 24, carbs: 3, fat: 1.5))
        ))
        var shake = porridge(yield: .servings(2))
        shake.ingredients.append(RecipeIngredient(food: whey.food, portion: .measure(Measure(name: "scoop", grams: 30), count: 1)))
        let recipe = try logbook.createRecipe(shake)

        try logbook.deleteCustomFood(id: whey.id)

        let found = try #require(try logbook.recipe(id: recipe.id))
        #expect(found == recipe)
        #expect(found.ingredients.last?.name == "Whey")
        #expect(found.ingredients.last?.food == whey.reference)
        #expect(found.nutrition.macros.calories.isClose(to: 1028))
    }

    @Test func deletingARecipeKeepsItsLogEntriesShowing() throws {
        let recipe = try logbook.createRecipe(porridge(yield: .cookedWeight(grams: 454)))
        let entry = try logbook.log(recipe.food, portion: .grams(100), to: .breakfast, on: logbook.today)

        try logbook.deleteRecipe(id: recipe.id)

        #expect(try logbook.recipe(id: recipe.id) == nil)
        #expect(try logbook.summary(for: logbook.today).entries(in: .breakfast) == [entry])
        #expect(throws: RecipeError.notFound) { try logbook.updateRecipe(recipe) }
        #expect(throws: RecipeError.notFound) { try logbook.deleteRecipe(id: recipe.id) }
    }
}
