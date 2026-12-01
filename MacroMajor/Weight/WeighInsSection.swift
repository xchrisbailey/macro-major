import Bedrock
import MacroMajorKit
import SwiftUI

/// Every Weigh-in, newest first; tap one to edit it, swipe to delete.
struct WeighInsSection: View {
    let weighIns: [WeighIn]
    let units: UnitSystem
    let onEdit: (WeighIn) -> Void
    let onDelete: (WeighIn) -> Void

    var body: some View {
        Section("Weigh-ins") {
            ForEach(weighIns.reversed()) { weighIn in
                Button {
                    onEdit(weighIn)
                } label: {
                    WeighInRow(weighIn: weighIn, units: units)
                }
                .swipeActions {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        onDelete(weighIn)
                    }
                }
            }
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithWeighIns()
    List {
        WeighInsSection(weighIns: (try? logbook.weightHistory())?.weighIns ?? [], units: .metric, onEdit: { _ in }, onDelete: { _ in })
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.previewWithWeighIns()
    List {
        WeighInsSection(weighIns: (try? logbook.weightHistory())?.weighIns ?? [], units: .imperial, onEdit: { _ in }, onDelete: { _ in })
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
