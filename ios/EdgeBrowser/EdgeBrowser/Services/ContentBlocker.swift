import Foundation
import WebKit

/// Compiles WKContentRuleList blocklists that back the Tracking Prevention setting, mirroring
/// Edge's Basic/Strict levels. Each rule matches the *resource* URL's host (via url-filter — not
/// if-domain, which matches the top-level page instead) and only fires for third-party loads, so
/// first-party site functionality keeps working while cross-site trackers get blocked.
final class ContentBlocker {
    static let shared = ContentBlocker()

    private let identifierBasic = "tracking-prevention-basic"
    private let identifierStrict = "tracking-prevention-strict"

    private let basicTrackerDomains = [
        "doubleclick.net", "googlesyndication.com", "googleadservices.com",
        "google-analytics.com", "scorecardresearch.com", "adnxs.com",
        "moatads.com", "outbrain.com", "taboola.com", "criteo.com",
        "quantserve.com", "mathtag.com", "rlcdn.com", "bluekai.com"
    ]

    private let strictAdditionalDomains = [
        "facebook.net", "amazon-adsystem.com", "adsrvr.org",
        "pubmatic.com", "rubiconproject.com", "openx.net", "casalemedia.com",
        "yieldmo.com", "demdex.net", "krxd.net", "exelator.com", "agkn.com",
        "tapad.com", "addthis.com", "chartbeat.com", "newrelic.com", "hotjar.com"
    ]

    func ruleList(for level: TrackingPreventionLevel, completion: @escaping (WKContentRuleList?) -> Void) {
        switch level {
        case .off:
            completion(nil)
        case .basic:
            compile(identifier: identifierBasic, domains: basicTrackerDomains, completion: completion)
        case .strict:
            compile(identifier: identifierStrict, domains: basicTrackerDomains + strictAdditionalDomains, completion: completion)
        }
    }

    private func compile(identifier: String, domains: [String], completion: @escaping (WKContentRuleList?) -> Void) {
        guard let json = Self.jsonRules(for: domains) else {
            completion(nil)
            return
        }
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: identifier, encodedContentRuleList: json) { ruleList, error in
            if let error {
                print("ContentBlocker: failed to compile rule list \(identifier): \(error)")
            }
            completion(ruleList)
        }
    }

    private static func jsonRules(for domains: [String]) -> String? {
        let rules: [[String: Any]] = domains.map { domain in
            let escapedDomain = NSRegularExpression.escapedPattern(for: domain)
            let pattern = "^https?://([a-z0-9-]+\\.)*\(escapedDomain)([/:?#]|$)"
            return [
                "trigger": [
                    "url-filter": pattern,
                    "load-type": ["third-party"],
                ],
                "action": ["type": "block"],
            ]
        }
        guard let data = try? JSONSerialization.data(withJSONObject: rules),
              let json = String(data: data, encoding: .utf8) else {
            return nil
        }
        return json
    }
}
