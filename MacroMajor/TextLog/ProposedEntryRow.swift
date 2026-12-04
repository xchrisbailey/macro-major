import Bedrock
import MacroMajorKit
import SwiftUI

/// One proposed Log entry: the matched Food, its Portion and Meal, and the calories from the
/// Food. Flags an item with no match or no Portion instead of guessing.
struct ProposedEntryRow: View {
    let entry: ProposedLogEntry

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                if let food = entry.food {
                    Text(food.name)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                } else {
                    Text("\(Image(systemName: "exclamationmark.triangle.fill")) No match")
                        .bedrockType(.body)
                        .foregroundStyle(Colors.warningText)
                }
                portionLine
                Text("You wrote “\(entry.item.written)”")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Spacer(minLength: Space.s2)
            if let nutrition = entry.nutrition {
                Text(nutrition.macros.calories.kilocalories, format: .kilocalories)
                    .bedrockType(.body.numeric)
                    .foregroundStyle(Colors.text)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var portionLine: some View {
        if let portion = entry.portion {
            Text("\(portion, format: .portion) · \(entry.meal.title)")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } else if entry.food != nil {
            Text("\(Image(systemName: "exclamationmark.triangle.fill")) Choose a portion")
                .bedrockType(.caption)
                .foregroundStyle(Colors.warningText)
        } else {
            Text("Choose a food · \(entry.meal.title)")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }
}

#Preview("Light") {
    List {
        ForEach(ProposedLogEntry.previews) { entry in
            ProposedEntryRow(entry: entry)
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        ForEach(ProposedLogEntry.previews) { entry in
            ProposedEntryRow(entry: entry)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
