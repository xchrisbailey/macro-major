import Bedrock
import MacroMajorKit
import SwiftUI

/// The proposed Log entries for a sentence. Each opens to be fixed; swiping removes one.
struct TextLogProposalList: View {
    let sentence: String
    @Binding var proposal: [ProposedLogEntry]
    let onEditSentence: () -> Void

    private var flaggedCount: Int {
        proposal.count { !$0.isReady }
    }

    private var totalCalories: Double {
        proposal.compactMap(\.nutrition).reduce(0) { $0 + $1.macros.calories }
    }

    var body: some View {
        List {
            Section {
                Text(sentence)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Button("Edit Sentence", systemImage: "pencil", action: onEditSentence)
            } header: {
                Text("You wrote")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)

            if !proposal.isEmpty {
                Section {
                    ForEach(proposal) { entry in
                        NavigationLink(value: TextLogRoute.entry(entry.id)) {
                            ProposedEntryRow(entry: entry)
                        }
                    }
                    .onDelete { proposal.remove(atOffsets: $0) }
                } header: {
                    Text("Proposed entries")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    footer
                }
                .listRowBackground(Colors.bgSurface)
            }
        }
        .overlay {
            if proposal.isEmpty {
                ContentUnavailableView {
                    Label("No foods found", systemImage: "text.magnifyingglass")
                } description: {
                    Text("Try naming each food and how much, like “2 eggs and a slice of toast”.")
                } actions: {
                    Button("Edit Sentence", action: onEditSentence)
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if flaggedCount > 0 {
                Text("Fix or remove ^[\(flaggedCount) flagged item](inflect: true) to log.")
                    .foregroundStyle(Colors.warningText)
            } else {
                Text("Total \(totalCalories.kilocalories, format: .kilocalories)")
                    .foregroundStyle(Colors.textMuted)
            }
            Text("Every number comes from the matched food. Tap an item to change it, or swipe to remove it.")
                .foregroundStyle(Colors.textMuted)
        }
        .bedrockType(.caption)
    }
}

#Preview("Light") {
    @Previewable @State var proposal = ProposedLogEntry.previews
    NavigationStack {
        TextLogProposalList(sentence: "2 tbsp hummus, 120 g banana, a cup of hummus and a flat white", proposal: $proposal, onEditSentence: {})
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var proposal = Array(ProposedLogEntry.previews.prefix(2))
    NavigationStack {
        TextLogProposalList(sentence: "2 tbsp hummus and 120 g banana", proposal: $proposal, onEditSentence: {})
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("Nothing found") {
    @Previewable @State var proposal: [ProposedLogEntry] = []
    NavigationStack {
        TextLogProposalList(sentence: "it was a good day", proposal: $proposal, onEditSentence: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}
