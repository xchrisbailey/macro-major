import Foundation
import MacroMajorKit
import Testing

private let sevenThirty = TimeOfDay(hour: 7, minute: 30)

struct ReminderTests {
    @Test func turningOnTheWeighInReminderAsksPermissionAndRemindsOnEachComingDay() async throws {
        // 9:00 on 1 Dec, so today's 7:30 has passed.
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let notifications = FakeNotificationScheduler()
        let reminders = Reminders(logbook: logbook, notifications: notifications)

        try await reminders.setTime(sevenThirty, for: .weighIn)
        #expect(notifications.snapshot.authorizationRequests == 0)

        try await reminders.turnOn(.weighIn)

        #expect(notifications.snapshot.authorizationRequests == 1)
        // The window is 30 Days from today: 1–30 Dec, less today.
        #expect(weighInDays(notifications) == (2...30).map(december))
        #expect(notifications.pending.allSatisfy { $0.kind == .weighIn && time(of: $0) == sevenThirty })
        #expect(try logbook.reminderSettings().weighIn == Reminder(isOn: true, time: sevenThirty))
    }

    @Test func noWeighInReminderIsPendingForADayThatHasAWeighIn() async throws {
        let clock = TestClock("2026-12-01T06:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        _ = try logbook.logWeighIn(Measurement(value: 81, unit: .kilograms), at: date("2026-11-30T21:00:00-05:00"))
        _ = try logbook.logWeighIn(Measurement(value: 81, unit: .kilograms), at: date("2026-12-03T07:00:00-05:00"))
        let notifications = FakeNotificationScheduler()
        let reminders = Reminders(logbook: logbook, notifications: notifications)

        try await reminders.turnOn(.weighIn)

        #expect(weighInDays(notifications) == ([1, 2] + Array(4...30)).map(december))
    }

    @Test func aReminderStaysOffWhenTheUserRefusesNotifications() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let notifications = FakeNotificationScheduler(allowsWhenAsked: false)
        let reminders = Reminders(logbook: logbook, notifications: notifications)

        await #expect(throws: ReminderError.notificationsDenied) {
            try await reminders.turnOn(.weighIn)
        }

        #expect(notifications.pending.isEmpty)
        #expect(try logbook.reminderSettings().weighIn.isOn == false)
    }

    @Test func aReminderStaysOffWhenItCantBeScheduled() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let notifications = FakeNotificationScheduler()
        notifications.failScheduling(with: ReminderError.notificationsDenied)
        let reminders = Reminders(logbook: logbook, notifications: notifications)

        await #expect(throws: ReminderError.notificationsDenied) {
            try await reminders.turnOn(.weighIn)
        }

        #expect(try logbook.reminderSettings().weighIn.isOn == false)
    }

    @Test func theCheckInReminderFallsOnTheComingCheckInDays() async throws {
        // Set up on Sunday 1 Nov, so the first Check-in is Sunday 15 Nov.
        let clock = TestClock("2026-11-01T08:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        try logbook.completeSetup(.worked)
        let notifications = FakeNotificationScheduler()
        let reminders = Reminders(logbook: logbook, notifications: notifications)

        try await reminders.turnOn(.checkIn)

        #expect(notifications.pending.map(\.trigger) == [
            .once(november(15), nineAM),
            .once(november(22), nineAM),
            .once(november(29), nineAM),
            .once(Day(year: 2026, month: 12, day: 6), nineAM),
        ])
        #expect(notifications.pending.allSatisfy { $0.kind == .checkIn })
    }

    @Test func answeringTodaysCheckInDropsTodaysReminder() async throws {
        let clock = TestClock("2026-11-01T08:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        try logbook.completeSetup(.worked)
        let notifications = FakeNotificationScheduler()
        let reminders = Reminders(logbook: logbook, notifications: notifications)
        try await reminders.turnOn(.checkIn)

        // Sunday 15 Nov, before the 9:00 reminder: the Check-in is due (held, no data).
        clock.set("2026-11-15T08:00:00-05:00")
        try await reminders.reschedule()
        #expect(notifications.pending.first?.trigger == .once(november(15), nineAM))

        let checkIn = try #require(logbook.checkInStatus().dueCheckIn)
        try logbook.decline(checkIn)
        try await reminders.reschedule()

        #expect(notifications.pending.map(\.trigger) == [
            .once(november(22), nineAM),
            .once(november(29), nineAM),
            .once(Day(year: 2026, month: 12, day: 6), nineAM),
            .once(Day(year: 2026, month: 12, day: 13), nineAM),
        ])
    }

    @Test func anUnansweredCheckInIsRemindedOnTheNextCheckInWeekday() async throws {
        let clock = TestClock("2026-11-01T08:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        try logbook.completeSetup(.worked)
        let notifications = FakeNotificationScheduler()
        let reminders = Reminders(logbook: logbook, notifications: notifications)
        try await reminders.turnOn(.checkIn)

        // Tuesday 17 Nov: Sunday's Check-in is still waiting for an answer.
        clock.set("2026-11-17T12:00:00-05:00")
        try await reminders.reschedule()

        #expect(notifications.pending.first?.trigger == .once(november(22), nineAM))
        #expect(notifications.pending.count == Reminders.checkInRemindersAhead)
    }

    @Test(.timeLimit(.minutes(1))) func movingTheCheckInWeekdayMovesItsReminders() async throws {
        let clock = TestClock("2026-11-01T08:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        try logbook.completeSetup(.worked)
        let notifications = FakeNotificationScheduler()
        let reminders = Reminders(logbook: logbook, notifications: notifications)
        try await reminders.turnOn(.checkIn)
        let keepingScheduled = Task { await reminders.keepScheduled() }
        defer { keepingScheduled.cancel() }

        // Wednesday: the first Check-in becomes Wednesday 18 Nov.
        try logbook.setCheckInWeekday(4)

        let wanted: [ScheduledReminder.Trigger] = [
            .once(november(18), nineAM),
            .once(november(25), nineAM),
            .once(Day(year: 2026, month: 12, day: 2), nineAM),
            .once(Day(year: 2026, month: 12, day: 9), nineAM),
        ]
        for await _ in notifications.pendingChanges where notifications.pending.map(\.trigger) == wanted {
            break
        }
        #expect(notifications.pending.map(\.trigger) == wanted)
    }

    @Test func thereAreNoCheckInRemindersBeforeSetup() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let notifications = FakeNotificationScheduler()
        let reminders = Reminders(logbook: logbook, notifications: notifications)

        try await reminders.turnOn(.checkIn)

        #expect(notifications.pending.isEmpty)
        #expect(try logbook.reminderSettings().checkIn.isOn)
    }

    @Test func turningAReminderOffRemovesItWithoutTouchingTheOther() async throws {
        let logbook = try Logbook.fixture(now: "2026-11-01T08:00:00-05:00")
        try logbook.completeSetup(.worked)
        let notifications = FakeNotificationScheduler()
        let reminders = Reminders(logbook: logbook, notifications: notifications)
        try await reminders.turnOn(.weighIn)
        try await reminders.turnOn(.checkIn)
        try await reminders.setTime(sevenThirty, for: .weighIn)
        #expect(notifications.pending.contains { $0.kind == .weighIn && time(of: $0) == sevenThirty })

        try await reminders.turnOff(.weighIn)

        #expect(notifications.pending.map(\.trigger) == [15, 22, 29].map { .once(november($0), nineAM) } + [.once(december(6), nineAM)])
        #expect(try logbook.reminderSettings().weighIn == Reminder(isOn: false, time: sevenThirty))
    }

    @Test func reschedulingNeverAsksForPermission() async throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        let notifications = FakeNotificationScheduler(authorization: .authorized)
        let reminders = Reminders(logbook: logbook, notifications: notifications)
        try await reminders.turnOn(.weighIn)
        notifications.setAuthorization(.denied)

        try await reminders.setTime(sevenThirty, for: .weighIn)
        try await reminders.reschedule()

        #expect(notifications.snapshot.authorizationRequests == 1)
        #expect(await reminders.notificationAuthorization() == .denied)
    }
}

private let nineAM = TimeOfDay(hour: 9, minute: 0)

private func november(_ dayOfNovember: Int) -> Day {
    Day(year: 2026, month: 11, day: dayOfNovember)
}

private func december(_ dayOfDecember: Int) -> Day {
    Day(year: 2026, month: 12, day: dayOfDecember)
}

/// The Days with a pending weigh-in reminder, in order.
private func weighInDays(_ notifications: FakeNotificationScheduler) -> [Day] {
    notifications.pending.filter { $0.kind == .weighIn }.map { reminder in
        switch reminder.trigger { case .once(let day, _): day }
    }.sorted()
}

private func time(of reminder: ScheduledReminder) -> TimeOfDay {
    switch reminder.trigger { case .once(_, let time): time }
}
