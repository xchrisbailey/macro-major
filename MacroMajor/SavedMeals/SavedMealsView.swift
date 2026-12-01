import Bedrock
import MacroMajorKit
import SwiftUI

/// Every Saved meal: tap one to edit it, or make a new one from scratch.
struct SavedMealsView: View {
    let logbook: Logbook
    let search: FoodSearch

    @State private var savedMeals: [SavedMeal]?
    @State private var editing: SavedMealDraft?
    @State private var errorMessage: String?

    var body: some View {
        List {
            if let savedMeals, !savedMeals.isEmpty {
                Section {
                    ForEach(savedMeals) { savedMeal in
                        Button {
                            edit(savedMeal)
                        } label: {
                            SavedMealSummaryRow(savedMeal: savedMeal)
                        }
                        .accessibilityHint(Text("Edits this Saved meal"))
                        .swipeActions(edge: .trailing) {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                delete(savedMeal)
                            }
                        }
                    }
                } footer: {
                    Text("Log a Saved meal from Add food. Deleting one leaves what was logged from it.")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                .listRowBackground(Colors.bgSurface)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .overlay {
            if savedMeals?.isEmpty == true {
                ContentUnavailableView {
                    Label("No Saved meals", systemImage: "fork.knife")
                } description: {
                    Text("Save a logged Meal from Today, or build one here, then log it from Add food in one go.")
                } actions: {
                    Button("New Saved meal", action: create)
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationTitle("Saved meals")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("New Saved meal", systemImage: "plus", action: create)
            }
        }
        .sheet(item: $editing) { draft in
            SavedMealEditor(logbook: logbook, search: search, draft: draft)
        }
        .alert("Can't change Saved meals", item: $errorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .task { await observeSavedMeals() }
    }

    private func create() {
        editing = .new()
    }

    private func edit(_ savedMeal: SavedMeal) {
        editing = SavedMealDraft(savedMeal: savedMeal, isNew: false)
    }

    private func delete(_ savedMeal: SavedMeal) {
        do {
            try logbook.deleteSavedMeal(id: savedMeal.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Keeps the list current as Saved meals change, from any window.
    private func observeSavedMeals() async {
        do {
            for try await savedMeals in logbook.savedMealsUpdates() {
                #if DEBUG
                if self.savedMeals == nil, DebugLaunchOptions.editsFirstSavedMeal, let first = savedMeals.first {
                    edit(first)
                }
                #endif
                self.savedMeals = savedMeals
            }
        } catch is CancellationError {
            // The view went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithSavedMeals()
    NavigationStack {
        SavedMealsView(logbook: logbook, search: .preview(logbook: logbook))
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.previewWithSavedMeals()
    NavigationStack {
        SavedMealsView(logbook: logbook, search: .preview(logbook: logbook))
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("Empty") {
    let logbook = Logbook.preview()
    NavigationStack {
        SavedMealsView(logbook: logbook, search: .preview(logbook: logbook))
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}
