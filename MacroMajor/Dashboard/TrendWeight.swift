import Bedrock
import MacroMajorKit
import SwiftUI

/// The Trend weight and weight chart through the selected Day, or a way to log the first Weigh-in.
struct TrendWeight: View {
    let logbook: Logbook
    let day: Day

    @State private var history: WeightHistory?
    @State private var units = UnitSystem.metric
    @State private var isLoggingWeighIn = false
    @State private var errorMessage: String?
    @Environment(\.locale) private var locale

    var body: some View {
        // One container whichever branch runs, so the card keeps a stable shape.
        VStack(alignment: .leading, spacing: Space.s3) {
            content
        }
        .sheet(isPresented: $isLoggingWeighIn) {
            WeighInForm(logbook: logbook, units: units)
        }
        .task { await observeUnits() }
        .task(id: day) { await observeHistory() }
    }

    @ContentBuilder
    private var content: some View {
        if let errorMessage {
            Text(errorMessage)
                .bedrockType(.body)
                .foregroundStyle(Colors.dangerText)
        } else if let history, let trendWeight = history.trendWeight(on: day) {
            TrendSummary(
                trendWeight: trendWeight,
                weekChange: history.weekChange(through: day, calendar: logbook.calendar),
                units: units
            )
            WeightChart(history: history, today: day, units: units, calendar: logbook.calendar)
        } else if history != nil {
            Text("Log your weight to start your Trend weight.")
                .bedrockType(.body)
                .foregroundStyle(Colors.textMuted)
            Button("Log Weigh-in", systemImage: "plus", action: logWeighIn)
                .buttonStyle(.bordered)
        } else {
            ProgressView()
                .frame(maxWidth: .infinity)
        }
    }

    private func logWeighIn() {
        isLoggingWeighIn = true
    }

    /// Follows the units the user chose on Weight or in Settings.
    private func observeUnits() async {
        do {
            for try await stored in logbook.unitSystemUpdates() {
                units = stored ?? UnitSystem(locale: locale)
            }
        } catch is CancellationError {
            // The dashboard went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Keeps the chart current as Weigh-ins are logged, edited or deleted, from any window.
    private func observeHistory() async {
        do {
            for try await history in logbook.weightHistoryUpdates(through: day) {
                self.history = history
            }
        } catch is CancellationError {
            // The Day changed or the dashboard went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithWeighIns()
    DashboardCard(title: "Weight") {
        TrendWeight(logbook: logbook, day: logbook.today)
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.previewWithWeighIns()
    DashboardCard(title: "Weight") {
        TrendWeight(logbook: logbook, day: logbook.today)
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("No Weigh-ins") {
    let logbook = Logbook.preview()
    DashboardCard(title: "Weight") {
        TrendWeight(logbook: logbook, day: logbook.today)
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}
