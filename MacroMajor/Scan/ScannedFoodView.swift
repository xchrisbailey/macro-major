import Bedrock
import MacroMajorKit
import SwiftUI

/// The product sheet: what a scanned barcode found, with the label's values per serving and
/// per 100 g, so the user can check them against the package before logging.
struct ScannedFoodView: View {
    let food: Food
    let serving: Measure?
    let barcode: Barcode
    let onLog: () -> Void

    var body: some View {
        Form {
            Section {
                Text(food.name)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                LabeledContent("Barcode") {
                    Text(barcode.digits)
                        .bedrockType(.body.numeric)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            .listRowBackground(Colors.bgSurface)

            if let serving {
                LabelNutritionSection(
                    title: Text(
                        "Per serving (\(serving.grams.grams, format: .grams))",
                        comment: "Nutrition section title for a scanned food; the placeholder is the serving's weight in grams"
                    ),
                    nutrition: food.nutrition(for: .measure(serving, count: 1))
                )
            }
            LabelNutritionSection(title: Text("Per 100 g"), nutrition: food.nutritionPer100Grams) {
                if food.source == .openFoodFacts {
                    Text("Data from Open Food Facts, which anyone can edit. Check it against the package.")
                } else {
                    Text(
                        "Data from \(food.source.title).",
                        comment: "Nutrition source for a scanned food; the placeholder is a source name, such as Open Food Facts"
                    )
                }
            }
        }
        .bedrockType(.body)
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .navigationTitle("Scanned food")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(
                    LocalizedStringResource("Log", comment: "Adds the scanned food to the log"),
                    systemImage: "plus",
                    action: onLog
                )
            }
        }
    }
}

#Preview("Light") {
    NavigationStack {
        ScannedFoodView(
            food: .previewYogurt,
            serving: Food.previewYogurt.measures.first,
            barcode: .preview("0894700010045"),
            onLog: {}
        )
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("No serving, dark") {
    NavigationStack {
        ScannedFoodView(food: .previewNutella, serving: nil, barcode: .preview("3017624010701"), onLog: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
