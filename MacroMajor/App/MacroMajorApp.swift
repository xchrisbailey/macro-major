import Bedrock
import MacroMajorKit
import SwiftUI

@main
struct MacroMajorApp: App {
    // Opened once per process and shared by every window, so all of them observe the same file.
    @State private var logbook = Result { try Logbook(database: .openDefault()) }
    @State private var genericFoods = GenericFoodsDatabase.bundled()

    var body: some Scene {
        WindowGroup {
            RootView(logbook: logbook, genericFoods: genericFoods)
                .tint(Colors.primary)
                .bedrockFontSet(.katagami)
        }
    }
}
