import Bedrock
import MacroMajorKit
import SwiftUI

/// Shows Today, or explains why the user database couldn't be opened.
struct RootView: View {
    let logbook: Result<Logbook, any Error>
    let genericFoods: GenericFoodsDatabase?

    var body: some View {
        switch logbook {
        case .success(let logbook):
            TodayView(logbook: logbook, genericFoods: genericFoods)
        case .failure(let error):
            ContentUnavailableView {
                Label("Can't open your log", systemImage: "exclamationmark.triangle")
            } description: {
                Text(error.localizedDescription)
            }
            .background(Colors.bg)
        }
    }
}
