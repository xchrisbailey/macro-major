import Bedrock
import MacroMajorKit
import SwiftUI

/// The right-hand side of the dashboard: Macro rings for the selected Day, the week's
/// Check-in and the Trend weight chart.
struct DashboardPanel: View {
    let logbook: Logbook
    let day: Day
    let summary: DaySummary?

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s4) {
                DashboardCard(title: "Macros") {
                    MacroRings(summary: summary)
                }
                // Above the chart: it's short, and a due Check-in should be in view on a
                // short window like the unfolded Duo's.
                DashboardCard(title: "Check-in") {
                    CheckInOverview(logbook: logbook)
                }
                DashboardCard(title: "Weight") {
                    TrendWeight(logbook: logbook, day: day)
                }
            }
            // No top padding: the first card lines up with the log's first row, which starts
            // right under the shared navigation bar.
            .padding([.horizontal, .bottom], Space.s4)
        }
        .background(Colors.bg)
    }
}

#Preview("Light", traits: .fixedLayout(width: 480, height: 900)) {
    let logbook = Logbook.preview()
    DashboardPanel(logbook: logbook, day: logbook.today, summary: try? logbook.summary(for: logbook.today))
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark", traits: .fixedLayout(width: 480, height: 900)) {
    let logbook = Logbook.previewWithWeighIns()
    DashboardPanel(logbook: logbook, day: logbook.today, summary: try? logbook.summary(for: logbook.today))
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
