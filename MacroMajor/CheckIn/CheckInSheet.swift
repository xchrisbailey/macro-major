import Bedrock
import MacroMajorKit
import SwiftUI

/// A due Check-in: the new Expenditure and proposed Targets to accept or decline, or why
/// the Targets are kept. Closing it without an answer leaves it for the next launch.
struct CheckInSheet: View {
    let logbook: Logbook
    let checkIn: CheckIn

    @State private var units = UnitSystem.metric
    @State private var errorMessage: String?
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                switch checkIn.outcome {
                case .proposal(let proposal):
                    CheckInTargetsSection(proposal: proposal)
                    CheckInExpenditureSection(proposal: proposal, units: units)
                case .held(let reasons):
                    CheckInHeldSection(reasons: reasons)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle("Check-in")
            .navigationSubtitle(checkIn.day.title(relativeTo: logbook.today, calendar: logbook.calendar))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                switch checkIn.outcome {
                case .proposal:
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Decline", systemImage: "xmark", action: decline)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Accept", systemImage: "checkmark", action: accept)
                    }
                case .held:
                    ToolbarItem(placement: .confirmationAction) {
                        Button("OK", systemImage: "checkmark", action: decline)
                    }
                }
            }
            .alert("Can't save this Check-in", item: $errorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onAppear(perform: loadUnits)
        }
    }

    private func loadUnits() {
        units = (try? logbook.unitSystem()) ?? UnitSystem(locale: locale)
    }

    private func accept() {
        do {
            try logbook.accept(checkIn)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Keeps the Targets; for a held Check-in this records that it was seen.
    private func decline() {
        do {
            try logbook.decline(checkIn)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithCheckIn()
    if case .due(let checkIn) = try? logbook.checkInStatus() {
        CheckInSheet(logbook: logbook, checkIn: checkIn)
            .tint(Colors.primary)
            .bedrockFontSet(.katagami)
    }
}

#Preview("Dark") {
    let logbook = Logbook.previewWithCheckIn()
    if case .due(let checkIn) = try? logbook.checkInStatus() {
        CheckInSheet(logbook: logbook, checkIn: checkIn)
            .tint(Colors.primary)
            .bedrockFontSet(.katagami)
            .preferredColorScheme(.dark)
    }
}

#Preview("Held") {
    let logbook = Logbook.previewWithCheckIn(logsEveryDay: false)
    if case .due(let checkIn) = try? logbook.checkInStatus() {
        CheckInSheet(logbook: logbook, checkIn: checkIn)
            .tint(Colors.primary)
            .bedrockFontSet(.katagami)
    }
}
