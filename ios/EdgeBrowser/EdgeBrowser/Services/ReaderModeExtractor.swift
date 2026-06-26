import Foundation

/// Lightweight, dependency-free article extraction (a small heuristic in the spirit of
/// Readability.js) injected into the page to power Reader Mode without bundling a third-party
/// library.
struct ReaderModeExtractor {
    struct Article {
        let title: String
        let html: String
        let byline: String?
    }

    /// Returns JS that resolves to `{available: Bool}` so the toolbar can show the Reader icon
    /// only when the heuristic finds a plausible article body.
    static let detectionScript = """
    (function() {
        var candidates = document.querySelectorAll('article, [role="article"], main, .article, .post, #content');
        var best = null, bestScore = 0;
        candidates.forEach(function(node) {
            var text = node.innerText || '';
            var score = text.length;
            if (score > bestScore) { bestScore = score; best = node; }
        });
        return { available: bestScore > 800 };
    })();
    """

    /// Extracts a simplified title/byline/HTML body for the reader view.
    static let extractionScript = """
    (function() {
        function pickArticleNode() {
            var candidates = document.querySelectorAll('article, [role="article"], main, .article, .post, #content');
            var best = null, bestScore = 0;
            candidates.forEach(function(node) {
                var text = node.innerText || '';
                if (text.length > bestScore) { bestScore = text.length; best = node; }
            });
            return best || document.body;
        }
        var node = pickArticleNode();
        var clone = node.cloneNode(true);
        clone.querySelectorAll('script, style, nav, footer, iframe, form, button, .ad, .ads, .advertisement').forEach(function(el) { el.remove(); });
        var byline = document.querySelector('[rel="author"], .author, .byline');
        return {
            title: document.title,
            html: clone.innerHTML,
            byline: byline ? byline.innerText.trim() : null
        };
    })();
    """
}
