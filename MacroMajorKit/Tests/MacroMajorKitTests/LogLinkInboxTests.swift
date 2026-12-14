import Foundation
import MacroMajorKit
import Testing

/// Links as the app receives them, in the order a person opens them.
private func logLink(_ calories: Int = 320) throws -> LogLink {
    let url = try #require(URL(string: "macromajor://log?name=Leftovers&calories=\(calories)"))
    return try LogLink(url: url, calendar: testCalendar)
}

struct LogLinkInboxTests {
    @Test func aLinkWithNothingInTheWayShowsAtOnce() throws {
        var inbox = LogLinkInbox()
        let link = try logLink()

        let step = inbox.receive(.success(link), isSetupShowing: false, isShowingOther: false)

        #expect(step == .show(.success(link)))
        #expect(inbox.phase == .empty)
        #expect(inbox.pending == nil)
    }

    @Test func aLinkArrivingDuringSetupWaitsForItToFinishOrBeSkipped() throws {
        var inbox = LogLinkInbox()
        let link = try logLink()

        #expect(inbox.receive(.success(link), isSetupShowing: true, isShowingOther: false) == .hold)
        #expect(inbox.phase == .waitingForSetup)

        #expect(inbox.setupFinished() == .afterDismissal)
        #expect(inbox.dismissalFinished() == .show(.success(link)))
        #expect(inbox.phase == .empty)
    }

    @Test func aNewLinkReplacesTheOneWaitingForSetup() throws {
        var inbox = LogLinkInbox()
        let first = try logLink(320)
        let second = try logLink(450)

        _ = inbox.receive(.success(first), isSetupShowing: true, isShowingOther: false)
        _ = inbox.receive(.success(second), isSetupShowing: true, isShowingOther: false)
        _ = inbox.setupFinished()

        #expect(inbox.dismissalFinished() == .show(.success(second)))
    }

    @Test func anInvalidLinkWaitsForSetupTooAndThenExplainsItself() throws {
        var inbox = LogLinkInbox()

        #expect(inbox.receive(.failure(.noNutrition), isSetupShowing: true, isShowingOther: false) == .hold)
        #expect(inbox.setupFinished() == .afterDismissal)
        #expect(inbox.dismissalFinished() == .show(.failure(.noNutrition)))
    }

    @Test func aLinkArrivingWhileAnotherIsShownReplacesIt() throws {
        var inbox = LogLinkInbox()
        let link = try logLink()

        #expect(inbox.receive(.success(link), isSetupShowing: false, isShowingOther: true) == .afterDismissal)
        #expect(inbox.dismissalFinished() == .show(.success(link)))
    }

    @Test func aSecondLinkArrivingWhileTheFirstGoesAwayWins() throws {
        var inbox = LogLinkInbox()
        let first = try logLink(320)
        let second = try logLink(450)

        #expect(inbox.receive(.success(first), isSetupShowing: false, isShowingOther: true) == .afterDismissal)
        // Nothing is on screen any more, but the sheet the first link replaced hasn't gone yet.
        #expect(inbox.receive(.success(second), isSetupShowing: false, isShowingOther: false) == .afterDismissal)

        #expect(inbox.dismissalFinished() == .show(.success(second)))
        // The second wait finishes after the first one already showed the newest link.
        #expect(inbox.dismissalFinished() == .nothing)
    }

    @Test func aLinkArrivingAfterSetupIsGoneReplacesTheHeldOneAtOnce() throws {
        var inbox = LogLinkInbox()
        let first = try logLink(320)
        let second = try logLink(450)

        _ = inbox.receive(.success(first), isSetupShowing: true, isShowingOther: false)

        #expect(inbox.receive(.success(second), isSetupShowing: false, isShowingOther: false) == .show(.success(second)))
        #expect(inbox.isEmpty)
    }

    @Test func aLinkArrivingAfterSetupFinishedShowsAtOnce() throws {
        var inbox = LogLinkInbox()
        let link = try logLink()

        _ = inbox.receive(.success(link), isSetupShowing: false, isShowingOther: false)

        #expect(inbox.setupFinished() == .nothing)
        #expect(inbox.dismissalFinished() == .nothing)
    }
}
