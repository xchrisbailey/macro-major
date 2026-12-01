import Bedrock
import MacroMajorKit
import SwiftUI

/// The Day's calories and Macros eaten against its Targets. Without Targets it only says so:
/// the log beside it already offers Set Targets as the view's one primary action.
struct MacroRings: View {
    let summary: DaySummary?

    var body: some View {
        // One container whichever branch runs, so the card keeps a stable shape.
        VStack(alignment: .leading) {
            content
        }
    }

    @ContentBuilder
    private var content: some View {
        if let summary, let targets = summary.targets {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s6) {
                    CalorieRing(eaten: summary.totals.calories, target: targets.macros.calories)
                    VStack(alignment: .leading, spacing: Space.s3) {
                        MacroRingRows(eaten: summary.totals, targets: targets)
                    }
                    .fixedSize()
                }
                VStack(alignment: .leading, spacing: Space.s4) {
                    CalorieRing(eaten: summary.totals.calories, target: targets.macros.calories)
                        .frame(maxWidth: .infinity)
                    MacroRingRows(eaten: summary.totals, targets: targets)
                }
            }
            .frame(maxWidth: .infinity)
        } else if summary != nil {
            Text("Set your Targets to see your progress.")
                .bedrockType(.body)
                .foregroundStyle(Colors.textMuted)
        } else {
            ProgressView()
                .frame(maxWidth: .infinity)
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    DashboardCard(title: "Macros") {
        MacroRings(summary: try? logbook.summary(for: logbook.today))
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    DashboardCard(title: "Macros") {
        MacroRings(summary: try? logbook.summary(for: logbook.today))
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("No Targets") {
    let logbook = Logbook.preview(withTargets: false)
    DashboardCard(title: "Macros") {
        MacroRings(summary: try? logbook.summary(for: logbook.today))
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}
