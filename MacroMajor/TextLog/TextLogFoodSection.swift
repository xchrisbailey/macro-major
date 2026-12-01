import Bedrock
import MacroMajorKit
import SwiftUI

/// One group of search results to pick a Food from; hidden when empty.
struct TextLogFoodSection: View {
    let title: LocalizedStringResource
    let foods: [Food]
    let onChoose: (Food) -> Void

    var body: some View {
        if !foods.isEmpty {
            Section {
                ForEach(foods) { food in
                    Button {
                        onChoose(food)
                    } label: {
                        FoodSearchRow(food: food)
                    }
                }
            } header: {
                Text(title)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)
        }
    }
}

#Preview("Light") {
    List {
        TextLogFoodSection(title: "Generic foods", foods: [.previewHummus, .previewBanana], onChoose: { _ in })
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        TextLogFoodSection(title: "History", foods: [.previewBanana], onChoose: { _ in })
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
