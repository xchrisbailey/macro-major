import CoreGraphics

/// Where the window is wide enough for the dashboard. Layout follows the window's width,
/// never fold state or device model.
enum DashboardWidth {
    /// The narrowest window that gets the dashboard. Chosen from the simulators: the
    /// folded iPhone Duo is 466 pt wide, half of the unfolded Duo in Split View about
    /// 475 pt and regular iPhones in portrait at most 440 pt, so all get one column; the
    /// unfolded Duo (about 951 pt) and iPhones in landscape get the dashboard.
    nonisolated static let minimum: CGFloat = 600
}
