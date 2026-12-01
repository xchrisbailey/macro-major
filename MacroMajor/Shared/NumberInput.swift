import Bedrock
import SwiftUI

/// A bare number field with its unit after it, for rows that hold more than one number.
struct NumberInput: View {
    let title: LocalizedStringResource
    let unit: LocalizedStringResource
    @Binding var value: Double?

    var body: some View {
        HStack(spacing: Space.s1) {
            TextField(title, value: $value, format: .number, prompt: Text(verbatim: "0"))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .bedrockType(.body.numeric)
                // Sized to the number rather than the row, so a pair sits together at the
                // trailing edge at any width, while staying wide enough to tap.
                .fixedSize()
                .frame(minWidth: Space.s12, alignment: .trailing)
            Text(unit)
                .bedrockType(.callout)
                .foregroundStyle(Colors.textMuted)
        }
    }
}

#Preview("Light") {
    @Previewable @State var feet: Double? = 5
    Form {
        NumberInput(title: "Feet", unit: "ft", value: $feet)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var inches: Double?
    Form {
        NumberInput(title: "Inches", unit: "in", value: $inches)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
