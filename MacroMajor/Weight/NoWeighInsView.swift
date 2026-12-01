import Bedrock
import SwiftUI

/// What Weight shows before the first Weigh-in.
struct NoWeighInsView: View {
    let onLogWeighIn: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("No Weigh-ins yet", systemImage: "scalemass")
        } description: {
            Text("Log your weight to start your Trend weight.")
        } actions: {
            Button("Log Weigh-in", action: onLogWeighIn)
                .buttonStyle(.borderedProminent)
        }
    }
}

#Preview("Light") {
    NoWeighInsView(onLogWeighIn: {})
        .background(Colors.bg)
        .tint(Colors.primary)
}

#Preview("Dark") {
    NoWeighInsView(onLogWeighIn: {})
        .background(Colors.bg)
        .tint(Colors.primary)
        .preferredColorScheme(.dark)
}
