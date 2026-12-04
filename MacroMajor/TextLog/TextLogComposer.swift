import Bedrock
import MacroMajorKit
import SwiftUI

/// Where the user types what they ate, and picks the Meal items go to unless the sentence
/// names one.
struct TextLogComposer: View {
    @Binding var sentence: String
    @Binding var meal: Meal
    let isReading: Bool
    var isSentenceFocused: FocusState<Bool>.Binding
    let onSubmit: () -> Void

    var body: some View {
        Form {
            Section {
                TextField(
                    "What you ate",
                    text: $sentence,
                    prompt: Text("2 eggs, a slice of sourdough and a flat white"),
                    axis: .vertical
                )
                .lineLimit(3...8)
                .focused(isSentenceFocused)
                .disabled(isReading)
                .onSubmit(onSubmit)
            } footer: {
                Text("Name each food and how much. Foods are matched with search, and nothing is logged until you confirm.")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)

            Section {
                Picker("Meal", selection: $meal) {
                    ForEach(Meal.allCases) { meal in
                        Text(meal.title).tag(meal)
                    }
                }
                if isReading {
                    LabeledContent("Reading your meal…") {
                        ProgressView()
                    }
                    .foregroundStyle(Colors.textMuted)
                }
            }
            .listRowBackground(Colors.bgSurface)
        }
        .bedrockType(.body)
    }
}

#Preview("Light") {
    @Previewable @State var sentence = ""
    @Previewable @State var meal = Meal.breakfast
    @Previewable @FocusState var isFocused: Bool
    NavigationStack {
        TextLogComposer(sentence: $sentence, meal: $meal, isReading: false, isSentenceFocused: $isFocused, onSubmit: {})
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark, reading") {
    @Previewable @State var sentence = "Greek yogurt with a handful of blueberries and a coffee"
    @Previewable @State var meal = Meal.breakfast
    @Previewable @FocusState var isFocused: Bool
    NavigationStack {
        TextLogComposer(sentence: $sentence, meal: $meal, isReading: true, isSentenceFocused: $isFocused, onSubmit: {})
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
