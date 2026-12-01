import MacroMajorKit
import SwiftUI

/// Protein, carbs and fat left, laid out by whichever stack contains them.
struct RemainingMacroCells: View {
    let remaining: Macros
    let targets: Targets

    var body: some View {
        RemainingMacro(title: "Protein", remaining: remaining.protein, target: targets.macros.protein)
        RemainingMacro(title: "Carbs", remaining: remaining.carbs, target: targets.macros.carbs)
        RemainingMacro(title: "Fat", remaining: remaining.fat, target: targets.macros.fat)
    }
}
