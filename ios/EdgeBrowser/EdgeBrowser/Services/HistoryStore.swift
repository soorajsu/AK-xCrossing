import Foundation

final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()

    @Published private(set) var entries: [HistoryEntry] = []

    private let store = JSONFileStore<[HistoryEntry]>(fileName: "history.json")
    private let maxEntries = 5000

    init() {
        entries = store.load(default: [])
    }

    /// Private tabs never call this, so InPrivate browsing leaves no trace here.
    func recordVisit(title: String, url: URL) {
        entries.insert(HistoryEntry(title: title.isEmpty ? url.absoluteString : title, urlString: url.absoluteString), at: 0)
        if entries.count > maxEntries {
            entries.removeLast(entries.count - maxEntries)
        }
        persist()
    }

    func clearAll() {
        entries.removeAll()
        persist()
    }

    func clearEntries(after date: Date) {
        entries.removeAll { $0.visitedAt >= date }
        persist()
    }

    func remove(at offsets: IndexSet, in section: [HistoryEntry]) {
        let idsToRemove = Set(offsets.map { section[$0].id })
        entries.removeAll { idsToRemove.contains($0.id) }
        persist()
    }

    var groupedByDay: [(day: Date, entries: [HistoryEntry])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.visitedAt) }
        return grouped.keys.sorted(by: >).map { day in (day: day, entries: grouped[day]!.sorted { $0.visitedAt > $1.visitedAt }) }
    }

    private func persist() {
        store.save(entries)
    }
}
