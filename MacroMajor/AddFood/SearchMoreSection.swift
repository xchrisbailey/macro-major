import Bedrock
import MacroMajorKit
import SwiftUI

/// "Search more", below the local results: a button that searches Open Food Facts by name,
/// then the products it found, a plain "nothing found", or why it couldn't search.
struct SearchMoreSection<Destination: Hashable>: View {
    let query: String
    let phase: SearchMorePhase?
    /// What tapping a found product does, the same as for local results.
    let pick: FoodSearchPick<Destination>
    let onSearch: () -> Void

    var body: some View {
        switch phase {
        case nil:
            Section {
                Button("Search Open Food Facts", systemImage: "globe", action: onSearch)
            } footer: {
                Text(
                    "Looks for “\(trimmedQuery)” in Open Food Facts, a free, crowd-sourced database of packaged foods.",
                    comment: "Under the Search Open Food Facts button; the placeholder is what the user typed"
                )
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)
        case .searching:
            Section {
                HStack(spacing: Space.s3) {
                    ProgressView()
                    Text("Searching Open Food Facts…")
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                }
                .accessibilityElement(children: .combine)
            } header: {
                header
            }
            .listRowBackground(Colors.bgSurface)
        case .found(let foods) where foods.isEmpty:
            Section {
                SearchMoreStatusRow(
                    title: Text(
                        "Open Food Facts has nothing for “\(trimmedQuery)”.",
                        comment: "Search more found no products; the placeholder is what the user typed"
                    ),
                    systemImage: "magnifyingglass"
                )
            } header: {
                header
            }
            .listRowBackground(Colors.bgSurface)
        case .found(let foods):
            FoodSearchSection(
                title: "Open Food Facts",
                foods: foods,
                credit: "Products from Open Food Facts, under the Open Database License.",
                pick: pick
            )
        case .failed(let failure):
            Section {
                SearchMoreStatusRow(
                    title: Text(failure.title),
                    message: failure.message,
                    systemImage: failure.systemImage,
                    isWarning: true
                )
                Button("Try Again", systemImage: "arrow.clockwise", action: onSearch)
            } header: {
                header
            }
            .listRowBackground(Colors.bgSurface)
        }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var header: some View {
        Text("Open Food Facts")
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
    }
}

#Preview("Light") {
    NavigationStack {
        List {
            SearchMoreSection(query: "greek yogurt", phase: nil, pick: .pushFood, onSearch: {})
            SearchMoreSection(query: "greek yogurt", phase: .searching, pick: .pushFood, onSearch: {})
            SearchMoreSection(query: "greek yogurt", phase: .found([.previewYogurt, .previewNutella]), pick: .pushFood, onSearch: {})
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        List {
            SearchMoreSection(query: "grandma's lasagne", phase: .found([]), pick: .pushFood, onSearch: {})
            SearchMoreSection(
                query: "greek yogurt",
                phase: .failed(SearchMoreFailure(OpenFoodFactsError.rateLimited(retryAt: .now.addingTimeInterval(45)))),
                pick: .pushFood,
                onSearch: {}
            )
            SearchMoreSection(query: "greek yogurt", phase: .failed(SearchMoreFailure(URLError(.notConnectedToInternet))), pick: .pushFood, onSearch: {})
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
