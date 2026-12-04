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
    /// Whether the read that filled the proposal matched nothing, so an empty list after
    /// removing entries isn't blamed on the sentence.
    @State private var readMatchedNothing = false
    @State private var isShowingProposal = false
    @State private var isReading = false
    @State private var path = NavigationPath()
    /// The read to run; each Find Foods makes a new one, which cancels any read before it.
    @State private var readRequest: ReadRequest?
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
                        readMatchedNothing: readMatchedNothing,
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
            .navigationDestination(for: TextLogRoute.self) { route in
                TextLogRouteView(
                    route: route,
                    textLog: textLog,
                    logbook: logbook,
                    proposal: $proposal,
                    onRemove: remove,
                    onPick: choose
                )
            }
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
        // Tied to the view's lifetime, so dismissing the sheet cancels a read in flight. The
        // capture list snapshots the request when the body evaluates, so a task started for nil
        // can't pick up a request set afterwards in onAppear.
        .task(id: readRequest) { [request = readRequest] in await readSentence(request) }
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

    /// Asks for a read of the sentence; the sheet's task runs it and cancels any earlier one.
    private func findFoods() {
        guard canFindFoods else { return }
        readRequest = ReadRequest(sentence: sentence, meal: meal)
    }

    /// Reads the text the request captured. A cancelled read must not clear the spinner or the
    /// request of a read that replaced it, so both resets check the request is still ours.
    private func readSentence(_ request: ReadRequest?) async {
        guard let request else { return }
        isReading = true
        defer {
            if readRequest?.id == request.id {
                readRequest = nil
                isReading = false
            }
        }
        do {
            let proposal = try await textLog.proposal(for: request.sentence, meal: request.meal)
            // The sheet may have closed, or the sentence been read again, while the model worked.
            try Task.checkCancellation()
            self.proposal = proposal
            readMatchedNothing = proposal.isEmpty
            path = NavigationPath()
            isShowingProposal = true
            #if DEBUG
            if let index = DebugLaunchOptions.textLogEntryIndex, proposal.indices.contains(index) {
                let id = proposal[index].id
                let routes: [TextLogRoute] = DebugLaunchOptions.opensTextLogFoodPicker ? [.entry(id), .chooseFood(id)] : [.entry(id)]
                path = NavigationPath(routes)
            }
            #endif
        } catch is CancellationError {
            // Dismissing the sheet or reading again cancelled the read; nothing to report.
        } catch {
            // A cancelled read can arrive as the model's own error rather than CancellationError.
            guard !Task.isCancelled else { return }
            // Any other model error (guardrails, unsupported language, busy) gets the same way out.
            errorMessage = String(localized: "Couldn't read that sentence. Try rewording it, or add foods one at a time.")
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
