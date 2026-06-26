import Foundation
import WebKit
import Combine

final class TabManager: ObservableObject {
    @Published private(set) var tabs: [BrowserTab] = []
    @Published var activeTabID: UUID?

    /// Shared, non-persistent data store for every InPrivate tab. Recreated whenever the last
    /// private tab closes so cookies/cache from one InPrivate session never leak into the next.
    private(set) var privateDataStore = WKWebsiteDataStore.nonPersistent()

    private let store = JSONFileStore<[PersistedTab]>(fileName: "tabs.json")

    var activeTab: BrowserTab? {
        guard let activeTabID else { return nil }
        return tabs.first { $0.id == activeTabID }
    }

    init() {
        restore()
        if tabs.isEmpty {
            _ = newTab(url: BrowserSettings.shared.homePageURL)
        }
    }

    @discardableResult
    func newTab(url: URL? = nil, isPrivate: Bool = false, makeActive: Bool = true) -> BrowserTab {
        let tab = BrowserTab(url: url, isPrivate: isPrivate)
        tabs.append(tab)
        if makeActive {
            activeTabID = tab.id
        }
        persist()
        return tab
    }

    func close(_ tab: BrowserTab) {
        guard let index = tabs.firstIndex(of: tab) else { return }
        tabs.remove(at: index)
        WebViewControllerRegistry.shared.removeController(for: tab.id)

        if tabs.filter({ $0.isPrivate }).isEmpty {
            privateDataStore = WKWebsiteDataStore.nonPersistent()
        }

        if activeTabID == tab.id {
            if tabs.isEmpty {
                activeTabID = nil
            } else {
                let newIndex = min(index, tabs.count - 1)
                activeTabID = tabs[newIndex].id
            }
        }

        if tabs.isEmpty {
            _ = newTab(url: BrowserSettings.shared.homePageURL)
        }
        persist()
    }

    func closeAll(isPrivate: Bool) {
        for tab in tabs where tab.isPrivate == isPrivate {
            close(tab)
        }
    }

    func select(_ tab: BrowserTab) {
        activeTabID = tab.id
    }

    func persist() {
        let persisted = tabs.filter { !$0.isPrivate }.map {
            PersistedTab(id: $0.id, urlString: $0.url?.absoluteString, title: $0.title)
        }
        store.save(persisted)
    }

    private func restore() {
        let persisted = store.load(default: [])
        tabs = persisted.map { saved in
            let tab = BrowserTab(id: saved.id, url: saved.urlString.flatMap(URL.init(string:)), isPrivate: false)
            tab.title = saved.title
            return tab
        }
        activeTabID = tabs.first?.id
    }
}
