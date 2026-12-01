import MacroMajorKit
import SwiftUI

/// Marks the Day so it counts toward Expenditure, or doesn't: incomplete when logging
/// stopped partway, complete when nothing was eaten on purpose.
struct DayMarkButton: View {
    let summary: DaySummary?
    let onMark: (DayMark?) -> Void

    var body: some View {
        if let summary {
            if summary.isEmpty {
                if summary.mark == .complete {
                    Button("Unmark Fasting Day", systemImage: "xmark.circle", action: clearMark)
                } else {
                    Button("Mark as Fasting Day", systemImage: "checkmark.circle", action: markComplete)
                }
            } else if summary.mark == .incomplete {
                Button("Mark Day Complete", systemImage: "checkmark.circle", action: clearMark)
            } else {
                Button("Mark Day Incomplete", systemImage: "circle.dashed", action: markIncomplete)
            }
        }
    }

    private func clearMark() {
        onMark(nil)
    }

    private func markComplete() {
        onMark(.complete)
    }

    private func markIncomplete() {
        onMark(.incomplete)
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    Menu("Day") {
        DayMarkButton(summary: try? logbook.summary(for: logbook.today), onMark: { _ in })
    }
}

#Preview("Dark") {
    let logbook = Logbook.preview(withEntries: false)
    Menu("Day") {
        DayMarkButton(summary: try? logbook.summary(for: logbook.today), onMark: { _ in })
    }
    .preferredColorScheme(.dark)
}
