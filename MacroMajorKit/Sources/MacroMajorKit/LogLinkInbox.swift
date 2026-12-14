import Foundation

/// Holds the one **Log link** the app is about to offer, when the way isn't clear yet: Setup
/// is still up, or the sheet the link replaces hasn't finished going away. SwiftUI drops a
/// sheet presented while another is dismissing, so the app asks the inbox what to do instead
/// of presenting straight away.
public struct LogLinkInbox: Hashable, Sendable {
    /// What the inbox is waiting on, if anything.
    public enum Phase: Hashable, Sendable {
        /// No link waiting.
        case empty
        /// A link arrived while Setup was up, so it waits for Setup to finish or be skipped.
        case waitingForSetup
        /// A link is due as soon as the screen it replaces, or Setup's cover, has gone.
        case waitingForDismissal
    }

    /// What the app should do with the link it just handed over.
    public enum Step: Hashable, Sendable {
        /// Show this link now.
        case show(Result<LogLink, LogLinkError>)
        /// Close what Today presents, wait for it to go, then call `dismissalFinished()`.
        case afterDismissal
        /// Nothing to show yet; Setup has the link.
        case hold
        /// No link waiting.
        case nothing
    }

    public private(set) var phase = Phase.empty
    /// The newest link handed over, kept while it waits.
    public private(set) var pending: Result<LogLink, LogLinkError>?

    public init() {}

    public var isEmpty: Bool { phase == .empty }

    /// Takes a link the app has just received.
    /// - Parameters:
    ///   - isSetupShowing: Setup's cover is up, so a sheet would be lost under it.
    ///   - isShowingOther: Today already presents a screen, sheet or alert, which has to
    ///     close before the link's own sheet goes up.
    public mutating func receive(
        _ result: Result<LogLink, LogLinkError>,
        isSetupShowing: Bool,
        isShowingOther: Bool
    ) -> Step {
        pending = result
        if isSetupShowing {
            phase = .waitingForSetup
            return .hold
        }
        // A second link arriving while the first waits out a dismissal replaces it, and
        // waits too, rather than presenting under the sheet that is still going away.
        if isShowingOther || phase == .waitingForDismissal {
            phase = .waitingForDismissal
            return .afterDismissal
        }
        pending = nil
        phase = .empty
        return .show(result)
    }

    /// Setup has finished or been skipped: a link held for it goes up once the cover has gone.
    public mutating func setupFinished() -> Step {
        guard pending != nil else { return .nothing }
        switch phase {
        case .waitingForSetup:
            phase = .waitingForDismissal
            return .afterDismissal
        case .waitingForDismissal:
            // The link was already waiting out a sheet, and that sheet was Setup's cover.
            return .afterDismissal
        case .empty:
            return .nothing
        }
    }

    /// The screen a waiting link replaces has gone, so the newest link can be shown.
    public mutating func dismissalFinished() -> Step {
        guard phase == .waitingForDismissal, let result = pending else { return .nothing }
        pending = nil
        phase = .empty
        return .show(result)
    }
}
