import Foundation

enum SearchEngine: String, CaseIterable, Identifiable, Codable {
    case bing
    case google
    case duckDuckGo
    case yahoo

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .bing: return "Bing"
        case .google: return "Google"
        case .duckDuckGo: return "DuckDuckGo"
        case .yahoo: return "Yahoo"
        }
    }

    func searchURL(for query: String) -> URL {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let template: String
        switch self {
        case .bing: template = "https://www.bing.com/search?q=%@"
        case .google: template = "https://www.google.com/search?q=%@"
        case .duckDuckGo: template = "https://duckduckgo.com/?q=%@"
        case .yahoo: template = "https://search.yahoo.com/search?p=%@"
        }
        let urlString = String(format: template, encoded)
        return URL(string: urlString) ?? URL(string: "https://www.bing.com")!
    }
}
