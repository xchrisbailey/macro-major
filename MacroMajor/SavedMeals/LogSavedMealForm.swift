import Bedrock
import MacroMajorKit
import SwiftUI

/// Logs a Saved meal into a Meal, one Log entry per item. Items can be adjusted or removed
/// for this log only; the Saved meal itself stays as it is.
struct LogSavedMealForm: View {
    let savedMeal: SavedMeal
    let logbook: Logbook
    let day: Day
    let onLogged: () -> Void

    @State private var meal: Meal
    @State private var items: [SavedMeal.Item]
    @State private var adjustingItem: SavedMeal.Item?
    @State private var logErrorMessage: String?

    init(savedMeal: SavedMeal, logbook: Logbook, day: Day, meal: Meal, onLogged: @escaping () -> Void) {
        self.savedMeal = savedMeal
        self.logbook = logbook
        self.day = day
        self.onLogged = onLogged
        _meal = State(initialValue: meal)
        _items = State(initialValue: savedMeal.items)
    }

    private var adjusted: SavedMeal {
        var adjusted = savedMeal
        adjusted.items = items
        return adjusted
    }

    var body: some View {
        Form {
            Section {
                Text(savedMeal.name)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                Picker("Meal", selection: $meal) {
                    ForEach(Meal.allCases) { meal in
                        Text(meal.title).tag(meal)
                    }
                }
                .bedrockType(.body)
            }
            .listRowBackground(Colors.bgSurface)

            SavedMealItemsSection(
                items: items,
                footer: "Changes here apply to this log only.",
                onAdjust: adjust,
                onRemove: remove
            ) {
                if items != savedMeal.items {
                    Button("Undo changes", systemImage: "arrow.uturn.backward", action: undoChanges)
                        .bedrockType(.body)
                }
            }

            if !items.isEmpty {
                SavedMealTotalsSection(totals: adjusted.totals)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .navigationTitle("Log Saved meal")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $adjustingItem) { item in
            SavedMealPortionForm(item: item, onAdjust: replace)
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Log", systemImage: "checkmark", role: .confirm, action: log)
                    .disabled(items.isEmpty)
            }
        }
        .alert("Can't log this Saved meal", item: $logErrorMessage) { _ in
        } message: { message in
            Text(message)
        }
        #if DEBUG
        .onAppear(perform: applyDebugLaunchOptions)
        #endif
    }

    private func adjust(_ item: SavedMeal.Item) {
        adjustingItem = item
    }

    private func replace(_ item: SavedMeal.Item) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        }
        adjustingItem = nil
    }

    private func remove(_ item: SavedMeal.Item) {
        items.removeAll { $0.id == item.id }
    }

    private func undoChanges() {
        items = savedMeal.items
    }

    private func log() {
        do {
            try logbook.log(adjusted, to: meal, on: day)
            onLogged()
        } catch {
            logErrorMessage = error.localizedDescription
        }
    }

    #if DEBUG
    private func applyDebugLaunchOptions() {
        if DebugLaunchOptions.dropsLastSavedMealItem, items == savedMeal.items, items.count > 1 {
            items.removeLast()
        }
        if DebugLaunchOptions.adjustsFirstSavedMealItem, adjustingItem == nil {
            adjustingItem = items.first { !$0.isQuickAdd }
        }
    }
    #endif
}

#Preview("Light") {
    let logbook = Logbook.preview()
    NavigationStack {
        LogSavedMealForm(savedMeal: .previewBreakfast, logbook: logbook, day: logbook.today, meal: .breakfast, onLogged: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    NavigationStack {
        LogSavedMealForm(savedMeal: .previewBreakfast, logbook: logbook, day: logbook.today, meal: .lunch, onLogged: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
