import Bedrock
import SwiftUI

/// The user's own Measures, added, edited and swiped away in place.
struct CustomFoodMeasuresSection: View {
    @Binding var measures: [MeasureDraft]

    var body: some View {
        Section {
            ForEach($measures) { $measure in
                MeasureDraftRow(measure: $measure)
            }
            .onDelete(perform: deleteMeasures)
            Button("Add Measure", systemImage: "plus", action: addMeasure)
        } header: {
            Text("Measures")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Other units to log it in, such as 1 slice (38 g). Grams and ounces are always offered.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }

    private func addMeasure() {
        measures.append(MeasureDraft())
    }

    private func deleteMeasures(at offsets: IndexSet) {
        measures.remove(atOffsets: offsets)
    }
}

#Preview("Light") {
    @Previewable @State var measures = CustomFoodDraft(.previewSourdough).measures
    Form {
        CustomFoodMeasuresSection(measures: $measures)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var measures: [MeasureDraft] = []
    Form {
        CustomFoodMeasuresSection(measures: $measures)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
