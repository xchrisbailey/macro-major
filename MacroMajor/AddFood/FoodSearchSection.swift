import Bedrock
import MacroMajorKit
import SwiftUI

/// One group of search results, such as History or Generic foods; hidden when empty. Each
/// row pushes `destination(food)`, the Food itself unless the stack routes differently.
struct FoodSearchSection<Destination: Hashable>: View {
    let title: LocalizedStringResource
    let foods: [Food]
    var credit: LocalizedStringResource?
    let destination: (Food) -> Destination

    var body: some View {
        if !foods.isEmpty {
            Section {
                ForEach(foods) { food in
                    NavigationLink(value: destination(food)) {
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

extension FoodSearchSection where Destination == Food {
    init(title: LocalizedStringResource, foods: [Food], credit: LocalizedStringResource? = nil) {
        self.init(title: title, foods: foods, credit: credit) { $0 }
    }
}

#Preview("Light") {
    NavigationStack {
        List {
            FoodSearchSection(title: "Generic foods", foods: [.previewHummus, .previewBanana], credit: "Generic foods from USDA FoodData Central.")
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        List {
            FoodSearchSection(title: "History", foods: [.previewBanana])
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
