import Bedrock
import MacroMajorKit
import SwiftUI

/// A reminder's on/off toggle, plus its time while it's on. Turning it on asks for
/// notification permission the first time.
struct ReminderRow: View {
    let title: LocalizedStringResource
    let timeLabel: LocalizedStringResource
    let kind: ReminderKind
    /// The reminder as stored; the toggle and time follow it.
    let stored: Reminder
    let reminders: Reminders
    let calendar: Calendar
    /// Called when the user refuses notifications, or has refused them before.
    let onRefused: () -> Void
    @Binding var errorMessage: String?

    @State private var isOn: Bool
    @State private var time: Date
    @State private var isTurningOn = false

    init(
        title: LocalizedStringResource,
        timeLabel: LocalizedStringResource,
        kind: ReminderKind,
        stored: Reminder,
        reminders: Reminders,
        calendar: Calendar,
        onRefused: @escaping () -> Void,
        errorMessage: Binding<String?>
    ) {
        self.title = title
        self.timeLabel = timeLabel
        self.kind = kind
        self.stored = stored
        self.reminders = reminders
        self.calendar = calendar
        self.onRefused = onRefused
        _errorMessage = errorMessage
        // Starts from what's stored, so the keyed tasks below find nothing to save on appear.
        _isOn = State(initialValue: stored.isOn)
        _time = State(initialValue: Self.date(for: stored.time, calendar: calendar))
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(title)
                .bedrockType(.body)
        }
        .disabled(isTurningOn)
        .onChange(of: stored) { _, newValue in
            isOn = newValue.isOn
            time = Self.date(for: newValue.time, calendar: calendar)
        }
        // Keyed tasks rather than unstructured ones, so quick changes save in order and a
        // value loaded from the database (equal to `stored`) isn't saved again.
        .task(id: isOn) { await saveIsOn(isOn) }
        .task(id: time) { await saveTime(time) }

        if isOn {
            DatePicker(selection: $time, displayedComponents: .hourAndMinute) {
                Text("Time")
                    .bedrockType(.body)
            }
            .accessibilityLabel(Text(timeLabel))
        }
    }

    /// The time today, for the picker; only its hour and minute matter.
    private static func date(for time: TimeOfDay, calendar: Calendar) -> Date {
        time.date(on: Day(.now, calendar: calendar), in: calendar)
    }

    private func saveIsOn(_ newValue: Bool) async {
        guard newValue != stored.isOn else { return }
        guard newValue else {
            do {
                try await reminders.turnOff(kind)
            } catch {
                isOn = stored.isOn
                errorMessage = error.localizedDescription
            }
            return
        }
        isTurningOn = true
        defer { isTurningOn = false }
        do {
            try await reminders.turnOn(kind)
        } catch ReminderError.notificationsDenied {
            isOn = false
            onRefused()
        } catch {
            isOn = stored.isOn
            errorMessage = error.localizedDescription
        }
    }

    private func saveTime(_ newValue: Date) async {
        let time = TimeOfDay(newValue, calendar: calendar)
        guard time != stored.time else { return }
        do {
            try await reminders.setTime(time, for: kind)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    @Previewable @State var errorMessage: String?
    let logbook = Logbook.preview()
    Form {
        ReminderRow(
            title: "Weigh-in reminder",
            timeLabel: "Weigh-in reminder time",
            kind: .weighIn,
            stored: Reminder(isOn: true, time: TimeOfDay(hour: 7, minute: 0)),
            reminders: Reminders(logbook: logbook, notifications: StubNotificationScheduler(authorization: .authorized)),
            calendar: logbook.calendar,
            onRefused: {},
            errorMessage: $errorMessage
        )
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var errorMessage: String?
    let logbook = Logbook.preview()
    Form {
        ReminderRow(
            title: "Check-in reminder",
            timeLabel: "Check-in reminder time",
            kind: .checkIn,
            stored: ReminderSettings.default.checkIn,
            reminders: Reminders(logbook: logbook, notifications: StubNotificationScheduler(authorization: .notDetermined)),
            calendar: logbook.calendar,
            onRefused: {},
            errorMessage: $errorMessage
        )
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
