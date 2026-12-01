import Bedrock
import MacroMajorKit
import SwiftUI

/// One group of search results, such as History or Generic foods; hidden when empty.
struct FoodSearchSection: View {
    let title: LocalizedStringResource
    let foods: [Food]
    var credit: LocalizedStringResource?

    var body: some View {
        if !foods.isEmpty {
            Section {
                ForEach(foods) { food in
                    NavigationLink(value: food) {
                        FoodSearchRow(food: food)
                    }
                }
            } header: {
                Text(title)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } footer: {
                if let credit {
                    Text(credit)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            .listRowBackground(Colors.bgSurface)
        }
    }
}

#Preview("Light") {
    NavigationStack {
        List {
            FoodSearchSection(title: "Generic foods", foods: [.previewHummus, .previewBanana], credit: "Generic foods from USDA FoodData Central.")
            FoodSearchSection(title: "Branded foods", foods: [.previewGreekYogurt], credit: "Branded foods from USDA FoodData Central.")
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        List {
            FoodSearchSection(title: "History", foods: [.previewBanana])
            FoodSearchSection(
                title: "Branded foods",
                foods: [.previewGreekYogurt, .previewPeanutButter],
                credit: "Branded foods from USDA FoodData Central."
            )
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
