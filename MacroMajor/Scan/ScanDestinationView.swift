import Bedrock
import MacroMajorKit
import SwiftUI

/// The screen for one step after a lookup: the product sheet, then the Portion screen.
struct ScanDestinationView: View {
    let destination: ScanDestination
    let logbook: Logbook
    let day: Day
    let meal: Meal
    /// The user chose to log the scanned Food; push its Portion screen.
    let onChoosePortion: (Food, Measure?) -> Void
    let onLogged: () -> Void

    var body: some View {
        switch destination {
        case .product(let food, let serving, let barcode):
            ScannedFoodView(food: food, serving: serving, barcode: barcode) {
                onChoosePortion(food, serving)
            }
        case .portion(let food, let serving):
            LogFoodForm(
                food: food,
                logbook: logbook,
                day: day,
                meal: meal,
                startingUnit: serving.map(PortionUnit.measure),
                onLogged: onLogged
            )
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    NavigationStack {
        ScanDestinationView(
            destination: .portion(.previewYogurt, serving: Food.previewYogurt.measures.first),
            logbook: logbook,
            day: logbook.today,
            meal: .breakfast,
            onChoosePortion: { _, _ in },
            onLogged: {}
        )
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    NavigationStack {
        ScanDestinationView(
            destination: .portion(.previewNutella, serving: nil),
            logbook: logbook,
            day: logbook.today,
            meal: .snacks,
            onChoosePortion: { _, _ in },
            onLogged: {}
        )
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
