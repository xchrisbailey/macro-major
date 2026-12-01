import Bedrock
import MacroMajorKit
import SwiftUI

// The whole Today view at the unfolded iPhone Duo's width, where it becomes the dashboard.

#Preview("Dashboard, light", traits: .fixedLayout(width: 951, height: 669)) {
    TodayView(logbook: .preview(), genericFoods: .bundled(), setupUnits: .metric)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dashboard, dark", traits: .fixedLayout(width: 951, height: 669)) {
    TodayView(logbook: .preview(), genericFoods: .bundled(), setupUnits: .metric)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
