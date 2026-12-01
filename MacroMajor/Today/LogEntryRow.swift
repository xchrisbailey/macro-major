import Bedrock
import MacroMajorKit
import SwiftUI

/// A Log entry's name, Macros and calories.
struct LogEntryRow: View {
    let entry: LogEntry

    private var macros: Macros { entry.nutrition.macros }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(entry.name ?? String(localized: "Quick add"))
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Group {
                    if let portion = entry.portion {
                        Text("\(portion.grams.grams, format: .grams) · Protein \(macros.protein.grams, format: .grams) · Carbs \(macros.carbs.grams, format: .grams) · Fat \(macros.fat.grams, format: .grams)")
                    } else {
                        Text("Protein \(macros.protein.grams, format: .grams) · Carbs \(macros.carbs.grams, format: .grams) · Fat \(macros.fat.grams, format: .grams)")
                    }
                }
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            }
            Spacer(minLength: Space.s2)
            Text(macros.calories.kilocalories, format: .kilocalories)
                .bedrockType(.body.numeric)
                .foregroundStyle(Colors.text)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    List {
        ForEach((try? logbook.summary(for: logbook.today))?.entries(in: .lunch) ?? []) { entry in
            LogEntryRow(entry: entry)
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    List {
        ForEach((try? logbook.summary(for: logbook.today))?.entries(in: .lunch) ?? []) { entry in
            LogEntryRow(entry: entry)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
