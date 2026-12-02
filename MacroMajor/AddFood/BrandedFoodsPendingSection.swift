import Bedrock
import MacroMajorKit
import SwiftUI

/// Takes the Branded foods group's place in search results while its asset pack isn't on
/// the phone, so the user knows packaged foods are missing for now rather than not found.
/// Shows nothing once the index is available.
struct BrandedFoodsPendingSection: View {
    let state: BrandedFoodsState

    var body: some View {
        if let note = state.pendingNote {
            Section {
                Label {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(note.title)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                        Text(note.message)
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                        if case .downloading(let fractionCompleted?) = state {
                            ProgressView(value: fractionCompleted)
                                .accessibilityLabel("Download progress")
                        }
                    }
                } icon: {
                    Image(systemName: note.systemImage)
                        .foregroundStyle(Colors.textMuted)
                }
                .accessibilityElement(children: .combine)
            } header: {
                Text("Branded foods")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)
        }
    }
}

/// What search says about Branded foods while their asset pack isn't on the phone.
struct BrandedFoodsPendingNote {
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let systemImage: String
}

extension BrandedFoodsState {
    /// `nil` once Branded foods can be searched.
    var pendingNote: BrandedFoodsPendingNote? {
        switch self {
        case .available:
            nil
        case .downloading:
            BrandedFoodsPendingNote(
                title: "Still downloading",
                message: "Packaged foods show up here once they've finished downloading.",
                systemImage: "arrow.down.circle"
            )
        case .notDownloaded:
            BrandedFoodsPendingNote(
                title: "Not downloaded yet",
                message: "Packaged foods download the next time you open Macro Major while online.",
                systemImage: "icloud.and.arrow.down"
            )
        }
    }
}

#Preview("Light") {
    List {
        BrandedFoodsPendingSection(state: .downloading(fractionCompleted: 0.42))
        BrandedFoodsPendingSection(state: .downloading(fractionCompleted: nil))
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        BrandedFoodsPendingSection(state: .downloading(fractionCompleted: 0.42))
        BrandedFoodsPendingSection(state: .notDownloaded)
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
