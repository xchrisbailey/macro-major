import Bedrock
import MacroMajorKit
import SwiftUI

@main
struct MacroMajorApp: App {
    // Opened once per process and shared by every window, so all of them observe the same file.
    @State private var logbook = Result { try Logbook(database: .openDefault()) }

    var body: some Scene {
        WindowGroup {
            RootView(logbook: logbook)
                .tint(Colors.primary)
                .bedrockFontSet(.katagami)
        }
    }
}
