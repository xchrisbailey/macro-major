import Bedrock
import MacroMajorKit
import SwiftUI

/// One group of search results, such as History or Generic foods; hidden when empty.
struct FoodSearchSection: View {
    let title: LocalizedStringResource
    let foods: [Food]
    /// Where the group's data comes from, with a link to the Sources and Licenses screen;
    /// the stack must register `attributionDestinations()`.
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
                    VStack(alignment: .leading, spacing: Space.s0) {
                        Text(credit)
                            .foregroundStyle(Colors.textMuted)
                        // Caption text alone is far shorter than the 44 pt minimum tap target.
                        NavigationLink("Sources and Licenses", value: AttributionRoute.sources)
                            .frame(minHeight: Space.s12)
                            .contentShape(.rect)
                    }
                    .bedrockType(.caption)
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
        }
        .attributionDestinations()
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
