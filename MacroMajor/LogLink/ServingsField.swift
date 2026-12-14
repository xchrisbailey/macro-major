import Bedrock
import SwiftUI

/// The servings of a Log link, typed as a decimal or stepped by half a serving.
struct ServingsField: View {
    @Binding var servings: Double?

    var body: some View {
        LabeledContent {
            HStack(spacing: Space.s2) {
                Button("Half a serving less", systemImage: "minus") { step(-0.5) }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                TextField("Servings", value: $servings, format: .number.precision(.fractionLength(0...2)))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .bedrockType(.body.numeric)
                    .fixedSize()
                    .frame(minWidth: Space.s12, alignment: .trailing)
                Button("Half a serving more", systemImage: "plus") { step(0.5) }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
            }
        } label: {
            Text("Servings")
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
    }

    /// Steps by half a serving without going below a quarter, rounding away the small
    /// errors adding 0.5 to a typed decimal leaves behind.
    private func step(_ amount: Double) {
        let stepped = ((servings ?? 1) + amount) * 100
        servings = max(0.25, stepped.rounded() / 100)
    }
}

#Preview("Light") {
    @Previewable @State var servings: Double? = 1.5
    Form {
        ServingsField(servings: $servings)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var servings: Double? = 0.5
    Form {
        ServingsField(servings: $servings)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
