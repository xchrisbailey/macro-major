import Bedrock
import SwiftUI

/// Deletes the Custom food after confirming; Log entries made with it stay.
struct DeleteCustomFoodSection: View {
    let onDelete: () -> Void

    @State private var isConfirming = false

    var body: some View {
        Section {
            Button("Delete Custom food", role: .destructive, action: confirm)
                .confirmationDialog("Delete this Custom food?", isPresented: $isConfirming, titleVisibility: .visible) {
                    Button("Delete Custom food", role: .destructive, action: onDelete)
                } message: {
                    Text("It won't appear in search any more. Foods you already logged stay in your log.")
                }
        }
        .listRowBackground(Colors.bgSurface)
    }

    private func confirm() {
        isConfirming = true
    }
}

#Preview("Light") {
    Form {
        DeleteCustomFoodSection(onDelete: {})
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        DeleteCustomFoodSection(onDelete: {})
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
