import Foundation

@MainActor
final class JournalViewModel: ObservableObject {
    @Published var entries: [TriageResult] = []
    @Published var isLoading: Bool = false

    var groupedEntries: [(Date, [TriageResult])] {
        let grouped = Dictionary(grouping: entries) { entry in
            Calendar.current.startOfDay(for: entry.createdAt)
        }
        return grouped.sorted { $0.key > $1.key }
    }

    func addEntry(_ result: TriageResult) {
        entries.insert(result, at: 0)
    }

    func removeEntry(at indexSet: IndexSet) {
        entries.remove(atOffsets: indexSet)
    }
}
