import Bedrock
import MacroMajorKit
import SwiftUI

/// Text log: the user describes what they ate in a sentence, then fixes, drops or confirms
/// the proposed Log entries. Nothing is logged until they tap Log.
struct TextLogSheet: View {
    let textLog: TextLog
    let logbook: Logbook
    let day: Day

    @State private var sentence = ""
    @State private var meal: Meal
    @State private var proposal: [ProposedLogEntry] = []
    @State private var isShowingProposal = false
    @State private var isReading = false
    @State private var path = NavigationPath()
    @State private var errorMessage: String?
    @FocusState private var isSentenceFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(textLog: TextLog, logbook: Logbook, day: Day, meal: Meal) {
        self.textLog = textLog
        self.logbook = logbook
        self.day = day
        _meal = State(initialValue: meal)
    }

    private var canFindFoods: Bool {
        !isReading && !sentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var canLog: Bool {
        !proposal.isEmpty && proposal.allSatisfy(\.isReady)
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if isShowingProposal {
                    TextLogProposalList(
                        sentence: sentence,
                        proposal: $proposal,
                        onEditSentence: editSentence
                    )
                } else {
                    TextLogComposer(
                        sentence: $sentence,
                        meal: $meal,
                        isReading: isReading,
                        isSentenceFocused: $isSentenceFocused,
                        onSubmit: findFoods
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle("Text Log")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: TextLogRoute.self, destination: destination)
            // The food picker's result credits link to Sources and Licenses.
            .attributionDestinations()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isShowingProposal {
                        Button("Log", systemImage: "checkmark", role: .confirm, action: logProposal)
                            .disabled(!canLog)
                    } else {
                        Button("Find Foods", systemImage: "text.magnifyingglass", action: findFoods)
                            .disabled(!canFindFoods)
                    }
                }
            }
            .alert("Can't do that", item: $errorMessage) { _ in
            } message: { message in
                Text(message)
            }
        }
        .onAppear(perform: start)
    }

    @ViewBuilder
    private func destination(for route: TextLogRoute) -> some View {
        switch route {
        case .entry(let id):
            if let index = proposal.firstIndex(where: { $0.id == id }) {
                ProposedEntryForm(entry: $proposal[index]) { remove(id) }
            }
        case .chooseFood(let id):
            if let entry = proposal.first(where: { $0.id == id }) {
                TextLogFoodPicker(search: textLog.search, logbook: logbook, query: entry.item.name) { food in
                    choose(food, for: id)
                }
            }
        }
    }

    private func start() {
        TextLog.prewarmOnDevice()
        isSentenceFocused = true
        #if DEBUG
        if let debugSentence = DebugLaunchOptions.textLogSentence, sentence.isEmpty {
            sentence = debugSentence
            findFoods()
        }
        #endif
    }

    private func close() {
        dismiss()
    }

    private func editSentence() {
        isShowingProposal = false
        isSentenceFocused = true
    }

    private func findFoods() {
        guard canFindFoods else { return }
        isReading = true
        Task {
            defer { isReading = false }
            do {
                proposal = try await textLog.proposal(for: sentence, meal: meal)
                path = NavigationPath()
                isShowingProposal = true
                #if DEBUG
                if let index = DebugLaunchOptions.textLogEntryIndex, proposal.indices.contains(index) {
                    let id = proposal[index].id
                    let routes: [TextLogRoute] = DebugLaunchOptions.opensTextLogFoodPicker ? [.entry(id), .chooseFood(id)] : [.entry(id)]
                    path = NavigationPath(routes)
                }
                #endif
            } catch {
                // Any model error (guardrails, unsupported language, busy) gets the same way out.
                errorMessage = String(localized: "Couldn't read that sentence. Try rewording it, or add foods one at a time.")
            }
        }
    }

    private func choose(_ food: Food, for id: ProposedLogEntry.ID) {
        guard let index = proposal.firstIndex(where: { $0.id == id }) else { return }
        proposal[index].choose(food)
        path.removeLast()
    }

    private func remove(_ id: ProposedLogEntry.ID) {
        path = NavigationPath()
        proposal.removeAll { $0.id == id }
    }

    private func logProposal() {
        do {
            try logbook.log(proposal, on: day)
            dismiss()
        } catch TextLogError.entryNotReady {
            errorMessage = String(localized: "Choose a food and portion for each item, or remove it.")
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#if DEBUG
#Preview("Light") {
    let logbook = Logbook.preview()
    TextLogSheet(
        textLog: TextLog(parser: CannedTextLogParser(), search: .preview(logbook: logbook)),
        logbook: logbook,
        day: logbook.today,
        meal: .breakfast
    )
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    TextLogSheet(
        textLog: TextLog(parser: CannedTextLogParser(), search: .preview(logbook: logbook)),
        logbook: logbook,
        day: logbook.today,
        meal: .lunch
    )
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
#endif
