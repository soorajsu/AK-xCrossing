import SwiftUI
import WebKit

struct ReaderModeView: View {
    let article: ReaderModeExtractor.Article
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            ReaderHTMLView(article: article, isDark: colorScheme == .dark)
                .navigationTitle("Reader")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Done") { dismiss() }
                    }
                }
        }
    }
}

private struct ReaderHTMLView: UIViewRepresentable {
    let article: ReaderModeExtractor.Article
    let isDark: Bool

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.isOpaque = false
        load(into: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        load(into: webView)
    }

    private func load(into webView: WKWebView) {
        let backgroundColor = isDark ? "#1c1c1e" : "#ffffff"
        let textColor = isDark ? "#f2f2f7" : "#1c1c1e"
        let html = """
        <html>
        <head>
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        body { font-family: -apple-system, system-ui; background: \(backgroundColor); color: \(textColor);
               padding: 20px; line-height: 1.5; font-size: 19px; }
        h1 { font-size: 26px; }
        img { max-width: 100%; height: auto; }
        a { color: #0078D4; }
        </style>
        </head>
        <body>
        <h1>\(article.title)</h1>
        \(article.byline.map { "<p style=\"color:#8e8e93;\">\($0)</p>" } ?? "")
        \(article.html)
        </body>
        </html>
        """
        webView.loadHTMLString(html, baseURL: nil)
    }
}
