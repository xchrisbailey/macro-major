import Bedrock
import MacroMajorKit
import SwiftUI

/// Says how a marked Day counts toward Expenditure.
struct DayMarkNote: View {
    let summary: DaySummary

    var body: some View {
        Label {
            Text(Self.message(for: summary) ?? "")
                .bedrockType(.callout)
                .foregroundStyle(Colors.text)
        } icon: {
            Image(systemName: summary.isLoggedDay ? "checkmark.circle" : "circle.dashed")
                .foregroundStyle(Colors.textMuted)
        }
    }

    /// Whether the Day's mark changes how it counts, so there's something to say.
    static func applies(to summary: DaySummary) -> Bool {
        message(for: summary) != nil
    }

    private static func message(for summary: DaySummary) -> LocalizedStringResource? {
        switch (summary.mark, summary.isEmpty) {
        case (.incomplete, false):
            "Marked incomplete, so this Day doesn't count toward your Expenditure."
        case (.complete, true):
            "Fasting day: counts as 0 kcal toward your Expenditure."
        default:
            nil
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    let _ = try? logbook.markDay(logbook.today, as: .incomplete)
    List {
        if let summary = try? logbook.summary(for: logbook.today), DayMarkNote.applies(to: summary) {
            DayMarkNote(summary: summary)
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview(withEntries: false)
    let _ = try? logbook.markDay(logbook.today, as: .complete)
    List {
        if let summary = try? logbook.summary(for: logbook.today), DayMarkNote.applies(to: summary) {
            DayMarkNote(summary: summary)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
