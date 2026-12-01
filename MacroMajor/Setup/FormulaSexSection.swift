import Bedrock
import MacroMajorKit
import SwiftUI

/// The sex question, labelled as an input to the formula and nothing more.
struct FormulaSexSection: View {
    @Binding var sex: Sex?

    var body: some View {
        Section {
            Picker(selection: $sex) {
                Text("Choose").tag(Sex?.none)
                ForEach(Sex.allCases) { sex in
                    Text(sex.title).tag(Optional(sex))
                }
            } label: {
                Text("Sex")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        } header: {
            Text("Formula input")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("The Mifflin-St Jeor formula uses this only to estimate your starting Expenditure. After a few Check-ins, your own intake and weight correct the estimate.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var sex: Sex?
    Form {
        FormulaSexSection(sex: $sex)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var sex: Sex? = .female
    Form {
        FormulaSexSection(sex: $sex)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
