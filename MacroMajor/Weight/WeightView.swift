import Bedrock
import MacroMajorKit
import SwiftUI

/// Trend weight, the weight chart, and every Weigh-in, newest first.
struct WeightView: View {
    let logbook: Logbook

    @State private var day: Day
    @State private var history: WeightHistory?
    @State private var storedUnits: UnitSystem?
    @State private var units = UnitSystem.metric
    @State private var isLoggingWeighIn: Bool
    @State private var editingWeighIn: WeighIn?
    @State private var errorMessage: String?
    @Environment(\.locale) private var locale

    init(logbook: Logbook) {
        self.logbook = logbook
        _day = State(initialValue: logbook.today)
        #if DEBUG
        // Lets simulator checks open the form directly: `simctl launch … -openWeight YES -logWeighIn YES`.
        _isLoggingWeighIn = State(initialValue: UserDefaults.standard.bool(forKey: "logWeighIn"))
        #else
        _isLoggingWeighIn = State(initialValue: false)
        #endif
    }

    var body: some View {
        List {
            if let history, let trendWeight = history.trendWeight(on: day) {
                Section {
                    TrendSummary(trendWeight: trendWeight, weekChange: weekChange(in: history), units: units)
                    WeightChart(history: history, today: day, units: units, calendar: logbook.calendar)
                }
                .listRowBackground(Colors.bgSurface)

                WeighInsSection(weighIns: history.weighIns, units: units, onEdit: edit, onDelete: delete)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .overlay {
            if history?.weighIns.isEmpty == true {
                NoWeighInsView(onLogWeighIn: logWeighIn)
            } else if history == nil {
                ProgressView()
            }
        }
        .navigationTitle("Weight")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Log Weigh-in", systemImage: "plus", action: logWeighIn)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Units", systemImage: "ruler") {
                    Picker("Units", selection: $units) {
                        ForEach(UnitSystem.allCases) { units in
                            Text(units.title).tag(units)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $isLoggingWeighIn) {
            WeighInForm(logbook: logbook, units: units)
        }
        .sheet(item: $editingWeighIn) { weighIn in
            WeighInForm(logbook: logbook, units: units, editing: weighIn)
        }
        .alert("Something went wrong", item: $errorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .onChange(of: units) { _, newValue in
            saveUnits(newValue)
        }
        .task { await observeUnits() }
        .task(id: day) { await observeHistory() }
        .task { await followMidnight() }
    }

    private func logWeighIn() {
        isLoggingWeighIn = true
    }

    private func weekChange(in history: WeightHistory) -> Measurement<UnitMass>? {
        guard let now = history.trendWeight(on: day),
              let weekAgo = history.trendWeight(on: day.adding(days: -7, calendar: logbook.calendar))
        else { return nil }
        return now - weekAgo
    }

    private func edit(_ weighIn: WeighIn) {
        editingWeighIn = weighIn
    }

    private func delete(_ weighIn: WeighIn) {
        do {
            try logbook.deleteWeighIn(id: weighIn.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Saves a units choice the user made; values loaded from the database come back
    /// through here too and are skipped, so a locale default is never stored as a choice.
    private func saveUnits(_ newValue: UnitSystem) {
        guard newValue != (storedUnits ?? UnitSystem(locale: locale)) else { return }
        do {
            try logbook.setUnitSystem(newValue)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Keeps the units in step with the user's choice, wherever it was made.
    private func observeUnits() async {
        do {
            for try await stored in logbook.unitSystemUpdates() {
                storedUnits = stored
                units = stored ?? UnitSystem(locale: locale)
            }
        } catch is CancellationError {
            // The view went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Moves the Trend weight on to the new Day at midnight, as Today does.
    private func followMidnight() async {
        let changes = NotificationCenter.default.notifications(named: UIApplication.significantTimeChangeNotification)
        for await _ in changes {
            day = logbook.today
        }
    }

    /// Keeps the history current as Weigh-ins are logged, edited or deleted, from any window.
    private func observeHistory() async {
        do {
            for try await history in logbook.weightHistoryUpdates(through: day) {
                self.history = history
            }
        } catch is CancellationError {
            // The view went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    NavigationStack {
        WeightView(logbook: .previewWithWeighIns())
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        WeightView(logbook: .previewWithWeighIns())
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("No Weigh-ins") {
    NavigationStack {
        WeightView(logbook: .preview())
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}
