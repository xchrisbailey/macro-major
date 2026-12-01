import Bedrock
import MacroMajorKit
import SwiftUI

/// A Saved meal item that opens its Portion when tapped; a Quick add item has no Portion to
/// change, so it's shown as is.
struct SavedMealItemButton: View {
    let item: SavedMeal.Item
    let onAdjust: (SavedMeal.Item) -> Void

    var body: some View {
        if item.isQuickAdd {
            SavedMealItemLabel(item: item)
        } else {
            Button(action: adjust) {
                SavedMealItemLabel(item: item)
            }
            .accessibilityHint(Text("Changes this item's portion"))
        }
    }

    private func adjust() {
        onAdjust(item)
    }
}

#Preview("Light") {
    List {
        ForEach(SavedMeal.previewBreakfast.items) { item in
            SavedMealItemButton(item: item, onAdjust: { _ in })
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        ForEach(SavedMeal.previewBreakfast.items) { item in
            SavedMealItemButton(item: item, onAdjust: { _ in })
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
