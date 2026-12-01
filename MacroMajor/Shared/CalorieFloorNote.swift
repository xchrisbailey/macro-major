import Bedrock
import MacroMajorKit
import SwiftUI

/// Says the calorie target was raised to the floor, so the Goal's weekly rate won't be reached.
struct CalorieFloorNote: View {
    let calorieTarget: CalorieTarget

    var body: some View {
        Label {
            Text("Calories were raised to \(calorieTarget.floor.kilocalories, format: .kilocalories), the least the app sets: 1,200 kcal or your resting energy, whichever is higher. At this target you won't reach your weekly rate.")
                .bedrockType(.callout)
                .foregroundStyle(Colors.text)
        } icon: {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(Colors.warningText)
        }
    }
}

#Preview("Light") {
    Form {
        CalorieFloorNote(calorieTarget: CalorieTarget(proposed: 1064, restingEnergy: 1345.25))
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        CalorieFloorNote(calorieTarget: CalorieTarget(proposed: 950, restingEnergy: 876.5))
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
