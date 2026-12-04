import Bedrock
import MacroMajorKit
import SwiftUI

/// A compact date picker for choosing which Day the log shows.
struct DayDatePicker: View {
    @Binding var day: Day
    let calendar: Calendar

    @State private var date: Date

    init(day: Binding<Day>, calendar: Calendar) {
        _day = day
        self.calendar = calendar
        _date = State(initialValue: day.wrappedValue.startDate(in: calendar))
    }

    var body: some View {
        DatePicker("Day", selection: $date, displayedComponents: .date)
            .labelsHidden()
            .bedrockType(.body)
            .onChange(of: date) { _, newDate in
                day = Day(newDate, calendar: calendar)
            }
            .onChange(of: day) { _, newDay in
                // Day buttons and midnight change the Day from outside the picker.
                if Day(date, calendar: calendar) != newDay {
                    date = newDay.startDate(in: calendar)
                }
            }
    }
}

#Preview("Light") {
    @Previewable @State var day = Day(.now, calendar: .current)
    DayDatePicker(day: $day, calendar: .current)
        .padding(Space.s4)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var day = Day(.now, calendar: .current)
    DayDatePicker(day: $day, calendar: .current)
        .padding(Space.s4)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
