import Bedrock
import MacroMajorKit
import SwiftUI

/// Picks a different Food for a proposed entry with the one search box, starting from the
/// name the user wrote, or makes a Custom food when nothing fits.
struct TextLogFoodPicker: View {
    let search: FoodSearch
    let logbook: Logbook
    /// The name the user wrote for the entry, used to fill the search box the first time.
    let initialQuery: String
    let onChoose: (Food) -> Void

    @State private var model = FoodSearchModel()
    @State private var isCreatingCustomFood = false

    init(search: FoodSearch, logbook: Logbook, query: String, onChoose: @escaping (Food) -> Void) {
        self.search = search
        self.logbook = logbook
        self.initialQuery = query
        self.onChoose = onChoose
    }

    var body: some View {
        List {
            FoodSearchResultsSections(model: model, brandedFoods: search.brandedFoodsState, pick: .chooseFood(onChoose))
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .overlay {
            FoodSearchEmptyState(model: model, search: search, onCreateCustomFood: createCustomFood)
        }
        .searchable(text: $model.query, prompt: Text("Search foods"))
        .onSubmit(of: .search, model.searchOpenFoodFacts)
        .autocorrectionDisabled()
        .navigationTitle("Choose Food")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isCreatingCustomFood) {
            CustomFoodForm(logbook: logbook, name: model.query, onSaved: customFoodCreated)
        }
        .alert("Can't search", item: $model.errorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .task(id: model.request) { await model.run(search) }
        // Search again once the branded foods index arrives or a refreshed one is opened.
        .onChange(of: search.brandedFoods) { model.searchAgain() }
        .onAppear(perform: startSearch)
    }

    private func startSearch() {
        if model.query.isEmpty {
            model.query = initialQuery
        }
    }

    private func createCustomFood() {
        isCreatingCustomFood = true
    }

    private func customFoodCreated(_ customFood: CustomFood) {
        onChoose(customFood.food)
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    NavigationStack {
        TextLogFoodPicker(search: .preview(logbook: logbook), logbook: logbook, query: "sourdough", onChoose: { _ in })
            .attributionDestinations()
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    NavigationStack {
        TextLogFoodPicker(search: .preview(logbook: logbook), logbook: logbook, query: "flat white", onChoose: { _ in })
            .attributionDestinations()
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
