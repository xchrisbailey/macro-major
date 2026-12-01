import Bedrock
import MacroMajorKit
import SwiftUI

/// How active the user is, with what each level means.
struct ActivityLevelSection: View {
    @Binding var selection: ActivityLevel?

    var body: some View {
        Section {
            Picker("Activity level", selection: $selection) {
                ForEach(ActivityLevel.allCases) { level in
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(level.title)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                        Text(level.detail)
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                    }
                    .tag(Optional(level))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } header: {
            Text("Activity level")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var level: ActivityLevel?
    Form {
        ActivityLevelSection(selection: $level)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var level: ActivityLevel? = .moderatelyActive
    Form {
        ActivityLevelSection(selection: $level)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
