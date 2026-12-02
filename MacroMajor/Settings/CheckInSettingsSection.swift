import Bedrock
import MacroMajorKit
import SwiftUI

/// The Check-in weekday and where the user stands with Check-ins.
struct CheckInSettingsSection: View {
    let logbook: Logbook
    /// 1 = Sunday … 7 = Saturday, or `nil` before setup and the first Log entry, when there
    /// are no Check-ins to move.
    @Binding var weekday: Int?

    var body: some View {
        Section {
            if weekday != nil {
                Picker("Check-in day", selection: $weekday) {
                    ForEach(weekdays, id: \.self) { weekday in
                        Text(logbook.calendar.weekdaySymbols[weekday - 1])
                            .tag(Optional(weekday))
                    }
                }
                .bedrockType(.body)
            }
            CheckInOverview(logbook: logbook)
        } header: {
            Text("Check-in")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Each week the Check-in re-estimates your Expenditure from what you ate on Logged days and your Trend weight, and proposes Targets for you to accept or decline.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }

    /// The week's days in the order the user's calendar starts its week.
    private var weekdays: [Int] {
        let first = logbook.calendar.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }
}

#Preview("Light") {
    @Previewable @State var weekday: Int? = 1
    Form {
        CheckInSettingsSection(logbook: .previewWithCheckIn(), weekday: $weekday)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var weekday: Int?
    Form {
        CheckInSettingsSection(logbook: .preview(), weekday: $weekday)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
