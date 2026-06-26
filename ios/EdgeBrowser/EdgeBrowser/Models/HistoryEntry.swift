import Foundation

struct HistoryEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var urlString: String
    var visitedAt: Date = Date()

    var url: URL? { URL(string: urlString) }
}
