import Bedrock
import MacroMajorKit
import SwiftUI

/// The week's Check-in, kept current as data changes, opening a due one in a sheet.
struct CheckInOverview: View {
    let logbook: Logbook

    @State private var status: CheckInStatus?
    @State private var openCheckIn: CheckIn?
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading) {
            if let errorMessage {
                Text(errorMessage)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.dangerText)
            } else if let status {
                CheckInStatusSummary(status: status, today: logbook.today, calendar: logbook.calendar) { checkIn in
                    openCheckIn = checkIn
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
            }
        }
        .sheet(item: $openCheckIn) { checkIn in
            CheckInSheet(logbook: logbook, checkIn: checkIn)
        }
        .task { await observeStatus() }
    }

    /// Follows logging, Weigh-ins, Targets and answers from any window.
    private func observeStatus() async {
        do {
            for try await status in logbook.checkInStatusUpdates() {
                self.status = status
            }
        } catch is CancellationError {
            // The view went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    DashboardCard(title: "Check-in") {
        CheckInOverview(logbook: .previewWithCheckIn())
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    DashboardCard(title: "Check-in") {
        CheckInOverview(logbook: .preview())
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
