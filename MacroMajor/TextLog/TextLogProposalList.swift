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
        if proposal.isEmpty {
            // Nothing to list, so say so instead of listing a sentence with nothing under it.
            // Scrolls when the sheet is too short for it, such as in landscape at the largest
            // text sizes, and centres when it fits.
            ScrollView {
                ContentUnavailableView {
                    Label("No foods found", systemImage: "text.magnifyingglass")
                } description: {
                    VStack(spacing: Space.s2) {
                        Text("You wrote “\(sentence)”")
                        Text("Try naming each food and how much, like “2 eggs and a slice of toast”.")
                    }
                } actions: {
                    Button("Edit Sentence", systemImage: "pencil", action: onEditSentence)
                        .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal, Space.s4)
            }
            .defaultScrollAnchor(.center, for: .alignment)
        } else {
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
