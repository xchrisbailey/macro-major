import MacroMajorKit
import SwiftUI

/// The screen for each step of fixing a proposed Log entry: another Food, or its Portion,
/// Meal or removal.
struct TextLogRouteView: View {
    let route: TextLogRoute
    let textLog: TextLog
    let logbook: Logbook
    /// The proposed entries. Routes carry ids rather than positions, so removing one can
    /// never leave this screen pointing past the end of the array.
    @Binding var proposal: [ProposedLogEntry]
    let onRemove: (ProposedLogEntry.ID) -> Void
    let onPick: (Food, ProposedLogEntry.ID) -> Void

    var body: some View {
        switch route {
        case .entry(let id):
            if let entry = proposal.first(where: { $0.id == id }) {
                ProposedEntryForm(entry: binding(for: entry)) {
                    onRemove(id)
                }
            }
        case .chooseFood(let id):
            if let entry = proposal.first(where: { $0.id == id }) {
                TextLogFoodPicker(search: textLog.search, logbook: logbook, query: entry.item.name) { food in
                    onPick(food, id)
                }
            }
        }
    }

    /// The entry as it is now. Looked up by id on every read and write, and a write after the
    /// entry was removed is dropped, so the form can't crash or resurrect it.
    private func binding(for entry: ProposedLogEntry) -> Binding<ProposedLogEntry> {
        Binding(
            get: { proposal.first { $0.id == entry.id } ?? entry },
            set: { updated in
                guard let index = proposal.firstIndex(where: { $0.id == updated.id }) else { return }
                proposal[index] = updated
            }
        )
    }
}
