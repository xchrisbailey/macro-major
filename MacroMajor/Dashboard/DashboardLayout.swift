import SwiftUI

/// Puts a panel beside the Today log once the window is wide enough for the dashboard.
///
/// The log stays the first child of the same stack in both layouts, so crossing the
/// threshold keeps its identity, and with it the scroll position and any open sheet.
struct DashboardLayout<Panel: View>: ViewModifier {
    let isWide: Bool
    @ContentBuilder let panel: Panel

    func body(content: Content) -> some View {
        HStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity)
            if isWide {
                panel
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

extension View {
    /// Shows `panel` to the right of this view when `isWide`.
    func dashboard<Panel: View>(isWide: Bool, @ContentBuilder panel: () -> Panel) -> some View {
        modifier(DashboardLayout(isWide: isWide, panel: panel))
    }

    /// Reports whether this view is wide enough for the dashboard, whenever that changes.
    func onDashboardWidthChange(_ action: @escaping (Bool) -> Void) -> some View {
        onGeometryChange(for: Bool.self) { proxy in
            proxy.size.width >= DashboardWidth.minimum
        } action: { isWide in
            action(isWide)
        }
    }
}
