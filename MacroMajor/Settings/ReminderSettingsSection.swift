import Bedrock
import MacroMajorKit
import SwiftUI

/// The opt-in weigh-in and Check-in reminders, and what to do when notifications are off.
struct ReminderSettingsSection: View {
    let logbook: Logbook
    let reminders: Reminders
    /// 1 = Sunday … 7 = Saturday, or `nil` before setup, when there are no Check-ins.
    let checkInWeekday: Int?
    @Binding var errorMessage: String?

    @State private var settings: ReminderSettings
    @State private var authorization: NotificationAuthorization?
    /// The user refused notifications while turning a reminder on.
    @State private var wasRefused = false
    @Environment(\.scenePhase) private var scenePhase

    init(logbook: Logbook, reminders: Reminders, checkInWeekday: Int?, errorMessage: Binding<String?>) {
        self.logbook = logbook
        self.reminders = reminders
        self.checkInWeekday = checkInWeekday
        _errorMessage = errorMessage
        _settings = State(initialValue: (try? logbook.reminderSettings()) ?? .default)
    }

    var body: some View {
        Section {
            // First, so it's in view beside the toggle that was just refused.
            if showsDeniedNote {
                NotificationsDeniedNote()
            }
            ReminderRow(
                title: "Weigh-in reminder",
                timeLabel: "Weigh-in reminder time",
                kind: .weighIn,
                stored: settings.weighIn,
                reminders: reminders,
                calendar: logbook.calendar,
                onRefused: noteRefusal,
                errorMessage: $errorMessage
            )
            ReminderRow(
                title: "Check-in reminder",
                timeLabel: "Check-in reminder time",
                kind: .checkIn,
                stored: settings.checkIn,
                reminders: reminders,
                calendar: logbook.calendar,
                onRefused: noteRefusal,
                errorMessage: $errorMessage
            )
        } header: {
            Text("Reminders")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            footer
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
        .task { await observeSettings() }
        .task(id: scenePhase) {
            // Notifications may have been allowed or refused in Settings meanwhile.
            guard scenePhase == .active else { return }
            authorization = await reminders.notificationAuthorization()
        }
    }

    private var footer: Text {
        if let checkInWeekday {
            let weekday = logbook.calendar.weekdaySymbols[checkInWeekday - 1]
            return Text(
                "The weigh-in reminder comes each day you haven't weighed in yet. The Check-in reminder comes on your Check-in day, \(weekday), when a Check-in is due.",
                comment: "Reminders footer. The placeholder is a weekday name, such as Sunday."
            )
        }
        return Text("The weigh-in reminder comes each day you haven't weighed in yet. Check-in reminders start once setup is done.")
    }

    /// Shown once the user has refused, or while a reminder is on that can't arrive.
    private var showsDeniedNote: Bool {
        authorization == .denied && (wasRefused || settings.weighIn.isOn || settings.checkIn.isOn)
    }

    private func noteRefusal() {
        wasRefused = true
        authorization = .denied
    }

    private func observeSettings() async {
        do {
            for try await stored in logbook.reminderSettingsUpdates() {
                settings = stored
            }
        } catch is CancellationError {
            // The view went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    @Previewable @State var errorMessage: String?
    let logbook = Logbook.preview()
    Form {
        ReminderSettingsSection(
            logbook: logbook,
            reminders: Reminders(logbook: logbook, notifications: StubNotificationScheduler(authorization: .authorized)),
            checkInWeekday: 1,
            errorMessage: $errorMessage
        )
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Before setup, dark") {
    @Previewable @State var errorMessage: String?
    let logbook = Logbook.preview()
    Form {
        ReminderSettingsSection(
            logbook: logbook,
            reminders: Reminders(logbook: logbook, notifications: StubNotificationScheduler(authorization: .denied)),
            checkInWeekday: nil,
            errorMessage: $errorMessage
        )
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
