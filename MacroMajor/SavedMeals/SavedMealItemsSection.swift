import Bedrock
import MacroMajorKit
import SwiftUI

/// A Saved meal's items: tap one to change its Portion, swipe to remove it. A Quick add item
/// has no Portion, so it can only be removed. `actions` follow the items as extra rows, such
/// as "Add food".
struct SavedMealItemsSection<Actions: View>: View {
    let items: [SavedMeal.Item]
    var footer: LocalizedStringResource?
    let onAdjust: (SavedMeal.Item) -> Void
    let onRemove: (SavedMeal.Item) -> Void
    @ContentBuilder let actions: Actions

    var body: some View {
        Section {
            ForEach(items) { item in
                // The VStack keeps every row the same shape whichever branch runs.
                VStack {
                    if item.isQuickAdd {
                        SavedMealItemLabel(item: item)
                    } else {
                        Button {
                            onAdjust(item)
                        } label: {
                            SavedMealItemLabel(item: item)
                        }
                        .accessibilityHint(Text("Changes this item's portion"))
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button("Remove", systemImage: "minus.circle", role: .destructive) {
                        onRemove(item)
                    }
                }
                .contextMenu {
                    if !item.isQuickAdd {
                        Button("Change portion", systemImage: "scalemass") {
                            onAdjust(item)
                        }
                    }
                    Button("Remove", systemImage: "minus.circle", role: .destructive) {
                        onRemove(item)
                    }
                }
            }
            actions
        } header: {
            Text("Items")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            if let footer {
                Text(footer)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    Form {
        SavedMealItemsSection(items: SavedMeal.previewBreakfast.items, onAdjust: { _ in }, onRemove: { _ in }) {
            Button("Add food", systemImage: "plus") {}
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        SavedMealItemsSection(
            items: SavedMeal.previewBreakfast.items,
            footer: "Changes here apply to this log only.",
            onAdjust: { _ in },
            onRemove: { _ in }
        ) {
            EmptyView()
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
