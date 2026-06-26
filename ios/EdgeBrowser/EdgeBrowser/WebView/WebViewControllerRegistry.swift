import Foundation

/// Keeps one WebViewController alive per tab for as long as the tab exists, so switching tabs
/// in the UI doesn't reload pages or lose scroll position. Entries are dropped when a tab closes.
final class WebViewControllerRegistry {
    static let shared = WebViewControllerRegistry()

    private var controllers: [UUID: WebViewController] = [:]

    func controller(for tab: BrowserTab, tabManager: TabManager) -> WebViewController {
        if let existing = controllers[tab.id] {
            return existing
        }
        let controller = WebViewController(tab: tab, tabManager: tabManager)
        controllers[tab.id] = controller
        return controller
    }

    func removeController(for tabID: UUID) {
        controllers[tabID] = nil
    }
}
