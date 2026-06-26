import SwiftUI
import WebKit
import UIKit

struct BrowserScreen: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject private var settings = BrowserSettings.shared
    @ObservedObject private var bookmarkStore = BookmarkStore.shared
    @ObservedObject private var historyStore = HistoryStore.shared
    @ObservedObject private var downloadManager = DownloadManager.shared

    @State private var addressText: String = ""
    @FocusState private var addressFieldFocused: Bool

    @State private var showingTabSwitcher = false
    @State private var showingFavorites = false
    @State private var showingHistory = false
    @State private var showingDownloads = false
    @State private var showingSettings = false
    @State private var showingMenu = false
    @State private var findInteractionActive = false
    @State private var readerArticle: ReaderModeExtractor.Article?

    var body: some View {
        VStack(spacing: 0) {
            if let tab = tabManager.activeTab {
                AddressBarView(
                    tab: tab,
                    addressText: $addressText,
                    isFocused: $addressFieldFocused,
                    bookmarkStore: bookmarkStore,
                    onSubmit: { submit($0, tab: tab) },
                    onReload: { controller(for: tab).reload() },
                    onStop: { controller(for: tab).stop() },
                    onToggleReader: { toggleReader(tab: tab) },
                    onToggleBookmark: { bookmarkStore.toggle(title: tab.title, url: tab.url ?? URL(string: "about:blank")!) }
                )

                if tab.isLoading {
                    ProgressView(value: tab.estimatedProgress)
                        .progressViewStyle(.linear)
                        .tint(tab.isPrivate ? .purple : .accentColor)
                        .frame(height: 2)
                }

                ZStack {
                    if tab.url == nil {
                        NewTabView(
                            bookmarkStore: bookmarkStore,
                            isPrivate: tab.isPrivate,
                            onSubmitQuery: { submit($0, tab: tab) },
                            onSelectFavorite: { load($0, tab: tab) }
                        )
                    } else {
                        WebViewRepresentable(controller: controller(for: tab), findInteractionActive: $findInteractionActive)
                    }
                }
                .frame(maxHeight: .infinity)

                Divider()

                ToolbarView(
                    tab: tab,
                    tabCount: tabManager.tabs.filter { $0.isPrivate == tab.isPrivate }.count,
                    onBack: { controller(for: tab).goBack() },
                    onForward: { controller(for: tab).goForward() },
                    onShare: { shareCurrentPage(tab: tab) },
                    onShowTabs: { showingTabSwitcher = true },
                    onShowMenu: { showingMenu = true }
                )
            }
        }
        .background(Color(uiColor: .systemBackground))
        .sheet(isPresented: $showingTabSwitcher) {
            TabSwitcherView(tabManager: tabManager) { _ in }
        }
        .sheet(isPresented: $showingFavorites) {
            FavoritesListView(bookmarkStore: bookmarkStore) { url in
                if let tab = tabManager.activeTab { load(url, tab: tab) }
            }
        }
        .sheet(isPresented: $showingHistory) {
            HistoryListView(historyStore: historyStore) { url in
                if let tab = tabManager.activeTab { load(url, tab: tab) }
            }
        }
        .sheet(isPresented: $showingDownloads) {
            DownloadsListView(downloadManager: downloadManager)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(
                settings: settings,
                historyStore: historyStore,
                bookmarkStore: bookmarkStore,
                downloadManager: downloadManager,
                onClearWebsiteData: clearWebsiteData
            )
        }
        .sheet(isPresented: $showingMenu) {
            if let tab = tabManager.activeTab {
                BrowserMenuView(
                    tab: tab,
                    onNewTab: { _ = tabManager.newTab(url: settings.homePageURL, isPrivate: false) },
                    onNewPrivateTab: { _ = tabManager.newTab(isPrivate: true) },
                    onShowFavorites: { showingFavorites = true },
                    onShowHistory: { showingHistory = true },
                    onShowDownloads: { showingDownloads = true },
                    onShowSettings: { showingSettings = true },
                    onFindOnPage: { findInteractionActive = true },
                    onToggleDesktopSite: { controller(for: tab).setDesktopSite(!tab.isDesktopSite) }
                )
            }
        }
        .sheet(item: $readerArticle) { article in
            ReaderModeView(article: article)
        }
    }

    private func controller(for tab: BrowserTab) -> WebViewController {
        let webViewController = WebViewControllerRegistry.shared.controller(for: tab, tabManager: tabManager)
        webViewController.onOpenNewTab = { url, isPrivate in
            _ = tabManager.newTab(url: url, isPrivate: isPrivate, makeActive: true)
        }
        webViewController.onReaderModeContentReady = { article in
            tab.isReaderActive = true
            readerArticle = article
        }
        return webViewController
    }

    private func submit(_ text: String, tab: BrowserTab) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let url = resolvedURL(from: trimmed) {
            load(url, tab: tab)
        } else {
            load(settings.searchEngine.searchURL(for: trimmed), tab: tab)
        }
        addressText = ""
    }

    private func resolvedURL(from text: String) -> URL? {
        let lower = text.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://"), let url = URL(string: text) {
            return url
        }
        let looksLikeDomain = !text.contains(" ") && text.contains(".")
        if looksLikeDomain, let url = URL(string: "https://\(text)") {
            return url
        }
        return nil
    }

    private func load(_ url: URL, tab: BrowserTab) {
        tab.isReaderActive = false
        controller(for: tab).load(url)
    }

    private func toggleReader(tab: BrowserTab) {
        if tab.isReaderActive {
            tab.isReaderActive = false
        } else {
            controller(for: tab).extractReaderContent()
        }
    }

    private func shareCurrentPage(tab: BrowserTab) {
        guard let url = tab.url else { return }
        let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        UIApplication.shared.topMostViewController?.present(activityVC, animated: true)
    }

    private func clearWebsiteData() {
        WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast) {}
    }
}

extension ReaderModeExtractor.Article: Identifiable {
    var id: String { title + String(html.prefix(32)) }
}
