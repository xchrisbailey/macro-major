import Bedrock
import SwiftUI

/// Deletes the Recipe after confirming; Log entries made with it stay.
struct DeleteRecipeSection: View {
    let onDelete: () -> Void

    @State private var isConfirming = false

    var body: some View {
        Section {
            Button("Delete Recipe", role: .destructive, action: confirm)
                .confirmationDialog("Delete this Recipe?", isPresented: $isConfirming, titleVisibility: .visible) {
                    Button("Delete Recipe", role: .destructive, action: onDelete)
                } message: {
                    Text("It won't appear in search any more. What you already logged stays in your log.")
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
        DeleteRecipeSection(onDelete: {})
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        DeleteRecipeSection(onDelete: {})
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
