import Foundation
import WebKit
import UIKit
import Combine

/// Owns one WKWebView for one BrowserTab and bridges its delegate callbacks / KVO into the
/// tab's @Published state so SwiftUI views stay in sync without polling.
final class WebViewController: NSObject {
    let tab: BrowserTab
    let webView: WKWebView
    weak var tabManager: TabManager?

    /// Set by the SwiftUI layer when the user taps a link that should open in a new tab.
    var onOpenNewTab: ((URL, Bool) -> Void)?
    var onReaderModeContentReady: ((ReaderModeExtractor.Article) -> Void)?

    private var observations: [NSKeyValueObservation] = []
    private var settingsCancellable: AnyCancellable?
    private let desktopUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

    init(tab: BrowserTab, tabManager: TabManager) {
        self.tab = tab
        self.tabManager = tabManager

        if BrowserSettings.shared.alwaysRequestDesktopSite {
            tab.isDesktopSite = true
        }

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = tab.isPrivate ? tabManager.privateDataStore : .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.upgradeKnownHostsToHTTPS = true
        configuration.defaultWebpagePreferences.preferredContentMode = tab.isDesktopSite ? .desktop : .mobile

        self.webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        if tab.isDesktopSite {
            webView.customUserAgent = desktopUserAgent
        }

        applyContentRuleLists()
        observeWebView()

        settingsCancellable = BrowserSettings.shared.$trackingPrevention
            .dropFirst()
            .sink { [weak self] _ in self?.applyContentRuleLists() }

        if let url = tab.url {
            load(url)
        }
    }

    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
    }

    func reload() { webView.reload() }
    func stop() { webView.stopLoading() }
    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }

    func setDesktopSite(_ desktop: Bool) {
        tab.isDesktopSite = desktop
        webView.customUserAgent = desktop ? desktopUserAgent : nil
        webView.configuration.defaultWebpagePreferences.preferredContentMode = desktop ? .desktop : .mobile
        webView.reload()
    }

    func applyContentRuleLists() {
        let level = BrowserSettings.shared.trackingPrevention
        webView.configuration.userContentController.removeAllContentRuleLists()
        ContentBlocker.shared.ruleList(for: level) { [weak self] ruleList in
            guard let self, let ruleList else { return }
            self.webView.configuration.userContentController.add(ruleList)
        }
    }

    func extractReaderContent() {
        webView.evaluateJavaScript(ReaderModeExtractor.extractionScript) { [weak self] result, _ in
            guard let dict = result as? [String: Any],
                  let html = dict["html"] as? String,
                  let title = dict["title"] as? String else { return }
            let article = ReaderModeExtractor.Article(title: title, html: html, byline: dict["byline"] as? String)
            DispatchQueue.main.async { self?.onReaderModeContentReady?(article) }
        }
    }

    func captureSnapshot() {
        let config = WKSnapshotConfiguration()
        webView.takeSnapshot(with: config) { [weak self] image, _ in
            guard let image else { return }
            self?.tab.snapshot = image.jpegData(compressionQuality: 0.6)
        }
    }

    private func observeWebView() {
        observations = [
            webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
                self?.tab.title = webView.title?.isEmpty == false ? webView.title! : (webView.url?.host ?? "New Tab")
            },
            webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
                self?.tab.url = webView.url
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                self?.tab.estimatedProgress = webView.estimatedProgress
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] webView, _ in
                self?.tab.isLoading = webView.isLoading
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] webView, _ in
                self?.tab.canGoBack = webView.canGoBack
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] webView, _ in
                self?.tab.canGoForward = webView.canGoForward
            },
        ]
    }
}

// MARK: - WKNavigationDelegate

extension WebViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, preferences: WKWebpagePreferences, decisionHandler: @escaping (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
        decisionHandler(.allow, preferences)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if navigationResponse.canShowMIMEType {
            decisionHandler(.allow)
        } else {
            decisionHandler(.download)
        }
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        DownloadManager.shared.beginDownload(download, suggestedFileName: navigationAction.request.url?.lastPathComponent)
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        DownloadManager.shared.beginDownload(download, suggestedFileName: navigationResponse.response.suggestedFilename)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if !tab.isPrivate, let url = webView.url {
            HistoryStore.shared.recordVisit(title: webView.title ?? url.absoluteString, url: url)
        }
        webView.evaluateJavaScript(ReaderModeExtractor.detectionScript) { [weak self] result, _ in
            guard let dict = result as? [String: Any], let available = dict["available"] as? Bool else { return }
            DispatchQueue.main.async { self?.tab.isReaderAvailable = available }
        }
        captureSnapshot()
    }
}

// MARK: - WKUIDelegate

extension WebViewController: WKUIDelegate {
    /// target="_blank" / window.open: open as a sibling tab instead of swallowing the navigation.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard let url = navigationAction.request.url else { return nil }
        // Anchor clicks (target="_blank") always open as a new tab; script-driven window.open
        // calls are treated as popups and dropped when popup blocking is enabled.
        if BrowserSettings.shared.blockPopups && navigationAction.navigationType != .linkActivated {
            return nil
        }
        onOpenNewTab?(url, tab.isPrivate)
        return nil
    }

    func webView(_ webView: WKWebView, contextMenuConfigurationForElement elementInfo: WKContextMenuElementInfo, completionHandler: @escaping (UIContextMenuConfiguration?) -> Void) {
        guard let url = elementInfo.linkURL else {
            completionHandler(nil)
            return
        }
        let configuration = UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in
            guard let self else { return nil }
            let openNewTab = UIAction(title: "Open in New Tab", image: UIImage(systemName: "plus.square")) { _ in
                self.onOpenNewTab?(url, false)
            }
            let openPrivateTab = UIAction(title: "Open in New InPrivate Tab", image: UIImage(systemName: "eyeglasses")) { _ in
                self.onOpenNewTab?(url, true)
            }
            let copyLink = UIAction(title: "Copy Link", image: UIImage(systemName: "doc.on.doc")) { _ in
                UIPasteboard.general.url = url
            }
            let share = UIAction(title: "Share Link", image: UIImage(systemName: "square.and.arrow.up")) { _ in
                let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                UIApplication.shared.topMostViewController?.present(activityVC, animated: true)
            }
            return UIMenu(title: url.absoluteString, children: [openNewTab, openPrivateTab, copyLink, share])
        }
        completionHandler(configuration)
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanel message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        presentAlert(title: nil, message: message, hasCancel: false) { _ in completionHandler() }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanel message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        presentAlert(title: nil, message: message, hasCancel: true) { confirmed in completionHandler(confirmed) }
    }

    private func presentAlert(title: String?, message: String, hasCancel: Bool, completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            if hasCancel {
                alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completion(false) })
            }
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completion(true) })
            UIApplication.shared.topMostViewController?.present(alert, animated: true)
        }
    }
}

extension UIApplication {
    var topMostViewController: UIViewController? {
        let keyWindow = connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        var top = keyWindow?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
