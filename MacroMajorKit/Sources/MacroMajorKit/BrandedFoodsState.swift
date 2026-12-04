/// Whether the branded foods index can be searched yet.
public enum BrandedFoodsState: Equatable, Sendable {
    /// The app hasn't looked for the pack yet; it does on the first `refresh()`. Search
    /// leaves Branded foods out without saying anything about a download.
    case unknown
    /// The index is on the phone and open.
    case available(BrandedFoodsIndex)
    /// The asset pack is downloading; `fractionCompleted` is `nil` until the system reports
    /// progress.
    case downloading(fractionCompleted: Double?)
    /// The asset pack isn't on the phone and isn't downloading, for example because the
    /// phone was offline. It's asked for again the next time the app comes to the front.
    case notDownloaded

    /// The open index, when there is one.
    public var index: BrandedFoodsIndex? {
        if case .available(let index) = self { index } else { nil }
    }
}
