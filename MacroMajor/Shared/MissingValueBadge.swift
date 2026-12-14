import Bedrock
import SwiftUI

/// Points out a value its sender left out, so the user can fill it in before saving.
struct MissingValueBadge: View {
    var body: some View {
        Text("Missing")
            .bedrockType(.caption)
            .foregroundStyle(Colors.warningText)
            .padding(.horizontal, Space.s2)
            .padding(.vertical, Space.s1)
            .background(Colors.warningSubtle, in: Capsule())
            .accessibilityLabel(Text("Missing from the link"))
    }
}

#Preview("Light") {
    Form {
        NutrientField(title: "Protein", unit: "g", value: .constant(nil), isMissing: true)
        NutrientField(title: "Carbs", unit: "g", value: .constant(nil))
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        NutrientField(title: "Protein", unit: "g", value: .constant(nil), isMissing: true)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
