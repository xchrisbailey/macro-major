import Bedrock
import MacroMajorKit
import SwiftUI

@main
struct MacroMajorApp: App {
    // Opened once per process and shared by every window, so all of them observe the same file.
    @State private var logbook = Result { try Logbook(database: .openDefault()) }
    @State private var genericFoods = GenericFoodsDatabase.bundled()
    @State private var brandedFoods = BrandedFoodsIndex.developmentCopy()

    var body: some Scene {
        WindowGroup {
            RootView(logbook: logbook, genericFoods: genericFoods, brandedFoods: brandedFoods)
                .tint(Colors.primary)
                .bedrockFontSet(.katagami)
        }
    }
}
