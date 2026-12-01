import Bedrock
import MacroMajorKit
import SwiftUI

/// What's left of today's calories, protein, carbs and fat, or a prompt to set Targets.
struct RemainingSummary: View {
    let summary: DaySummary?
    let onSetTargets: () -> Void

    var body: some View {
        // One container whichever branch runs, so the List row keeps a stable shape.
        VStack(alignment: .leading) {
            content
        }
    }

    @ContentBuilder
    private var content: some View {
        if let summary, let targets = summary.targets, let remaining = summary.remaining {
            VStack(alignment: .leading, spacing: Space.s4) {
                RemainingCalories(remaining: remaining.calories, target: targets.macros.calories)
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: Space.s4) {
                        RemainingMacroCells(remaining: remaining, targets: targets)
                    }
                    VStack(alignment: .leading, spacing: Space.s3) {
                        RemainingMacroCells(remaining: remaining, targets: targets)
                    }
                }
            }
            .padding(.vertical, Space.s2)
        } else if summary != nil {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Set your Targets to see what's left today.")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.textMuted)
                Button("Set Targets", action: onSetTargets)
                    .buttonStyle(.borderedProminent)
            }
            .padding(.vertical, Space.s2)
        } else {
            ProgressView()
                .frame(maxWidth: .infinity)
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    List {
        RemainingSummary(summary: try? logbook.summary(for: logbook.today), onSetTargets: {})
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview(withTargets: false)
    List {
        RemainingSummary(summary: try? logbook.summary(for: logbook.today), onSetTargets: {})
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
