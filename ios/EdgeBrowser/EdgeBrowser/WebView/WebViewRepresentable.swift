import SwiftUI
import WebKit

struct WebViewRepresentable: UIViewRepresentable {
    let controller: WebViewController
    @Binding var findInteractionActive: Bool

    func makeUIView(context: Context) -> WKWebView {
        let webView = controller.webView
        webView.isFindInteractionEnabled = true
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(context.coordinator, action: #selector(Coordinator.handleRefresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refreshControl
        webView.scrollView.bounces = true
        context.coordinator.controller = controller
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if findInteractionActive {
            webView.findInteraction?.presentFindNavigator(showingReplace: false)
        } else {
            webView.findInteraction?.dismissFindNavigator()
        }
        webView.scrollView.refreshControl?.endRefreshing()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject {
        var controller: WebViewController?

        @objc func handleRefresh(_ sender: UIRefreshControl) {
            controller?.reload()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                sender.endRefreshing()
            }
        }
    }
}
