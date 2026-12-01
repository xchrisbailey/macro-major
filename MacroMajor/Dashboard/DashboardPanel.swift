import Bedrock
import MacroMajorKit
import SwiftUI

/// The right-hand side of the dashboard: Macro rings and the Trend weight chart for the
/// selected Day, and the week's Check-in.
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
                DashboardCard(title: "Weight") {
                    TrendWeight(logbook: logbook, day: day)
                }
                DashboardCard(title: "Check-in") {
                    CheckInOverview(logbook: logbook)
                }
            }
            .padding(Space.s4)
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
