import Foundation

final class BrowserTab: Identifiable, ObservableObject, Equatable {
    let id: UUID
    let isPrivate: Bool

    @Published var url: URL?
    @Published var title: String = "New Tab"
    @Published var faviconURL: URL?
    @Published var estimatedProgress: Double = 0
    @Published var isLoading: Bool = false
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var snapshot: Data?
    @Published var isDesktopSite: Bool = false
    @Published var isReaderAvailable: Bool = false
    @Published var isReaderActive: Bool = false

    /// Opaque WKWebView interaction state captured on background, used to restore the page
    /// without a network refetch. Only meaningful for non-private tabs.
    var interactionStateData: Data?

    init(id: UUID = UUID(), url: URL? = nil, isPrivate: Bool = false) {
        self.id = id
        self.url = url
        self.isPrivate = isPrivate
    }

    static func == (lhs: BrowserTab, rhs: BrowserTab) -> Bool {
        lhs.id == rhs.id
    }
}

/// Lightweight value used to persist tab state to disk between launches.
struct PersistedTab: Codable, Identifiable {
    var id: UUID
    var urlString: String?
    var title: String
}
