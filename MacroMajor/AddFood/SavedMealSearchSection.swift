import Bedrock
import MacroMajorKit
import SwiftUI

/// Saved meals in search: tap one to review and adjust it before logging, or swipe to log it
/// as it is in one go. Hidden when empty.
struct SavedMealSearchSection: View {
    let savedMeals: [SavedMeal]
    let meal: Meal
    let onLog: (SavedMeal) -> Void

    private var logTitle: LocalizedStringResource {
        LocalizedStringResource(
            "Log to \(meal.title)",
            comment: "Logs a Saved meal to the given Meal; the placeholder is a Meal name, such as Lunch"
        )
    }

    var body: some View {
        if !savedMeals.isEmpty {
            Section {
                ForEach(savedMeals) { savedMeal in
                    NavigationLink(value: savedMeal) {
                        SavedMealSummaryRow(savedMeal: savedMeal)
                    }
                    .swipeActions(edge: .leading) {
                        Button(logTitle, systemImage: "checkmark") {
                            onLog(savedMeal)
                        }
                        .tint(Colors.primary)
                    }
                    .contextMenu {
                        Button(logTitle, systemImage: "checkmark") {
                            onLog(savedMeal)
                        }
                    }
                }
            } header: {
                Text("Saved meals")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)
        }
    }
}

#Preview("Light") {
    NavigationStack {
        List {
            SavedMealSearchSection(savedMeals: [.previewBreakfast], meal: .breakfast, onLog: { _ in })
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        List {
            SavedMealSearchSection(savedMeals: [.previewBreakfast], meal: .lunch, onLog: { _ in })
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
