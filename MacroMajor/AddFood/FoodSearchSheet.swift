import Bedrock
import MacroMajorKit
import SwiftUI

/// The one search box: finds a Saved meal or a Food as the user types, then opens it to log.
/// Before anything is typed it lists the Saved meals.
struct FoodSearchSheet: View {
    let search: FoodSearch
    let logbook: Logbook
    let day: Day
    let meal: Meal

    @State private var model = FoodSearchModel(includesSavedMeals: true)
    @State private var path = NavigationPath()
    @State private var savedMeals: [SavedMeal] = []
    @State private var logErrorMessage: String?
    @State private var isCreatingCustomFood = false
    @State private var isCreatingRecipe = false
    @State private var isScanning = false
    @FocusState private var isSearchFocused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack(path: $path) {
            List {
                // The toolbar is hidden while the search field is active, and the Saved meals
                // list replaces the empty state's Scan button, so offer scanning here.
                if model.isQueryBlank, !savedMeals.isEmpty {
                    Section {
                        Button("Scan Barcode", systemImage: "barcode.viewfinder", action: scanBarcode)
                    }
                    .listRowBackground(Colors.bgSurface)
                }
                SavedMealSearchSection(savedMeals: shownSavedMeals, meal: meal, onLog: log)
                FoodSearchResultsSections(model: model, brandedFoods: search.brandedFoodsState, pick: .pushFood)
                if !model.isEmpty {
                    // The toolbar is hidden while the search field is active, so offer it here too.
                    Section {
                        Button("New Custom food", systemImage: "plus", action: createCustomFood)
                        Button("New Recipe", systemImage: "frying.pan", action: createRecipe)
                        Button("Scan Barcode", systemImage: "barcode.viewfinder", action: scanBarcode)
                    }
                    .listRowBackground(Colors.bgSurface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .overlay {
                // Before typing, the Saved meals list takes the empty state's place.
                if !model.isQueryBlank || savedMeals.isEmpty {
                    FoodSearchEmptyState(
                        model: model,
                        search: search,
                        onCreateCustomFood: createCustomFood,
                        onScanBarcode: scanBarcode
                    )
                }
            }
            .searchable(text: $model.query, prompt: Text("Search foods"))
            .searchFocused($isSearchFocused)
            .onSubmit(of: .search, model.searchOpenFoodFacts)
            .autocorrectionDisabled()
            .navigationTitle(
                Text(
                    "Add to \(meal.title)",
                    comment: "Food search sheet title; the placeholder is a Meal name, such as Lunch"
                )
            )
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Food.self) { food in
                LogFoodForm(food: food, logbook: logbook, search: search, day: day, meal: meal, onLogged: close)
            }
            .attributionDestinations()
            .navigationDestination(for: SavedMeal.self) { savedMeal in
                LogSavedMealForm(savedMeal: savedMeal, logbook: logbook, day: day, meal: meal, onLogged: close)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Scan Barcode", systemImage: "barcode.viewfinder", action: scanBarcode)
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu("New", systemImage: "plus") {
                        Button("New Custom food", systemImage: "square.and.pencil", action: createCustomFood)
                        Button("New Recipe", systemImage: "frying.pan", action: createRecipe)
                    }
                }
            }
            .sheet(isPresented: $isCreatingCustomFood) {
                CustomFoodForm(logbook: logbook, name: model.query, onSaved: customFoodCreated)
            }
            .sheet(isPresented: $isCreatingRecipe) {
                RecipeForm(logbook: logbook, search: search, name: model.query, onSaved: recipeCreated)
            }
            .sheet(isPresented: $isScanning) {
                BarcodeScanSheet(
                    lookup: BarcodeLookup(logbook: logbook, brandedFoods: search.brandedFoods, openFoodFacts: .app),
                    logbook: logbook,
                    day: day,
                    meal: meal,
                    onLogged: close,
                    onSearchInstead: searchInstead
                )
            }
            .alert("Can't search", item: $model.errorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .alert("Can't log this Saved meal", item: $logErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .task(id: model.request) { await runSearch() }
            // Search again once the branded foods index arrives or a refreshed one is opened.
            .onChange(of: search.brandedFoods) { model.searchAgain() }
            .task { await observeSavedMeals() }
            .onChange(of: path.isEmpty, pathEmptinessChanged)
            .onAppear(perform: focusSearch)
            #if DEBUG
            .task { await openDebugForms() }
            .task { await openDebugScanner() }
            #endif
        }
    }

    private func focusSearch() {
        isSearchFocused = true
        #if DEBUG
        if let debugQuery = DebugLaunchOptions.foodQuery, model.query.isEmpty {
            model.query = debugQuery
        }
        #endif
    }

    #if DEBUG
    /// A sheet presented while this sheet is still appearing is dropped, so wait for it first.
    private func openDebugForms() async {
        guard DebugLaunchOptions.opensNewCustomFood || DebugLaunchOptions.opensNewRecipe else { return }
        try? await Task.sleep(for: .seconds(1))
        isCreatingCustomFood = DebugLaunchOptions.opensNewCustomFood
        isCreatingRecipe = DebugLaunchOptions.opensNewRecipe
    }

    private func openDebugScanner() async {
        guard DebugLaunchOptions.opensScanner else { return }
        try? await Task.sleep(for: .seconds(1))
        isScanning = true
    }
    #endif

    /// Back from the Portion screen, where a Custom food or Recipe may have been edited or deleted.
    private func pathEmptinessChanged(wasEmpty: Bool, isEmpty: Bool) {
        if isEmpty { model.searchAgain() }
    }

    private func createCustomFood() {
        isCreatingCustomFood = true
    }

    private func createRecipe() {
        isCreatingRecipe = true
    }

    /// Opens the new Recipe's Portion screen so it can be logged straight away.
    private func recipeCreated(_ recipe: Recipe) {
        model.searchAgain()
        path = NavigationPath([recipe.food])
    }

    private func scanBarcode() {
        isScanning = true
    }

    /// The scanner couldn't help, so put the user in the search box.
    private func searchInstead() {
        isScanning = false
        isSearchFocused = true
    }

    /// Opens the new Custom food's Portion screen so it can be logged straight away.
    private func customFoodCreated(_ customFood: CustomFood) {
        model.searchAgain()
        path = NavigationPath([customFood.food])
    }

    /// Every Saved meal before anything is typed, then the ones matching the query.
    private var shownSavedMeals: [SavedMeal] {
        model.isQueryBlank ? savedMeals : model.results.savedMeals
    }

    private func close() {
        dismiss()
    }

    /// Logs the Saved meal as it is, from the row's swipe or context menu.
    private func log(_ savedMeal: SavedMeal) {
        do {
            try logbook.log(savedMeal, to: meal, on: day)
            close()
        } catch {
            logErrorMessage = error.localizedDescription
        }
    }

    private func observeSavedMeals() async {
        do {
            for try await savedMeals in logbook.savedMealsUpdates() {
                self.savedMeals = savedMeals
                #if DEBUG
                if DebugLaunchOptions.opensFirstSavedMeal, model.isQueryBlank, path.isEmpty, let first = savedMeals.first {
                    path.append(first)
                }
                #endif
            }
        } catch is CancellationError {
            // The sheet closed.
        } catch {
            model.errorMessage = error.localizedDescription
        }
    }

    private func runSearch() async {
        let found = await model.run(search)
        #if DEBUG
        if let found { followDebugOptions(after: found) }
        #endif
    }

    #if DEBUG
    private func followDebugOptions(after found: FoodSearchResults) {
        if DebugLaunchOptions.opensFirstSavedMeal, path.isEmpty, let first = found.savedMeals.first {
            path.append(first)
        }
        if DebugLaunchOptions.opensFirstFood, path.isEmpty, let first = found.firstFood {
            path.append(first)
        }
        if DebugLaunchOptions.searchesMore, model.query == DebugLaunchOptions.foodQuery {
            // As if the keyboard's Search key was pressed, which also puts the keyboard away.
            isSearchFocused = false
            model.searchOpenFoodFacts()
        }
    }
    #endif
}

#Preview("Light") {
    let logbook = Logbook.preview()
    FoodSearchSheet(search: .preview(logbook: logbook), logbook: logbook, day: logbook.today, meal: .lunch)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    FoodSearchSheet(search: .preview(logbook: logbook), logbook: logbook, day: logbook.today, meal: .snacks)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
