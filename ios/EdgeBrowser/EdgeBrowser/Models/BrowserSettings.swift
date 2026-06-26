import Foundation
import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable, Codable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum TrackingPreventionLevel: String, CaseIterable, Identifiable, Codable {
    case off
    case basic
    case strict

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .off: return "Off"
        case .basic: return "Basic"
        case .strict: return "Strict"
        }
    }

    var description: String {
        switch self {
        case .off: return "Allows most trackers used by sites to personalize content and ads."
        case .basic: return "Blocks known malicious trackers and the most pervasive cross-site trackers."
        case .strict: return "Blocks the majority of trackers across all sites. Some sites may not behave as expected."
        }
    }
}

/// Backed by @Published (not @AppStorage) so changes propagate through `objectWillChange` to
/// every view observing the shared instance — @AppStorage only auto-invalidates when used
/// directly inside a View, not when wrapped inside a plain ObservableObject like this one.
final class BrowserSettings: ObservableObject {
    static let shared = BrowserSettings()

    private enum Keys {
        static let searchEngine = "settings.searchEngine"
        static let appearance = "settings.appearance"
        static let trackingPrevention = "settings.trackingPrevention"
        static let homePageURL = "settings.homePageURL"
        static let alwaysDesktopSite = "settings.alwaysDesktopSite"
        static let blockPopups = "settings.blockPopups"
    }

    @Published var searchEngine: SearchEngine {
        didSet { defaults.set(searchEngine.rawValue, forKey: Keys.searchEngine) }
    }
    @Published var appearance: AppearanceMode {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }
    @Published var trackingPrevention: TrackingPreventionLevel {
        didSet { defaults.set(trackingPrevention.rawValue, forKey: Keys.trackingPrevention) }
    }
    @Published var homePageURLString: String {
        didSet { defaults.set(homePageURLString, forKey: Keys.homePageURL) }
    }
    @Published var alwaysRequestDesktopSite: Bool {
        didSet { defaults.set(alwaysRequestDesktopSite, forKey: Keys.alwaysDesktopSite) }
    }
    @Published var blockPopups: Bool {
        didSet { defaults.set(blockPopups, forKey: Keys.blockPopups) }
    }

    var homePageURL: URL {
        URL(string: homePageURLString) ?? URL(string: "https://www.bing.com")!
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        searchEngine = SearchEngine(rawValue: defaults.string(forKey: Keys.searchEngine) ?? "") ?? .bing
        appearance = AppearanceMode(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        trackingPrevention = TrackingPreventionLevel(rawValue: defaults.string(forKey: Keys.trackingPrevention) ?? "") ?? .basic
        homePageURLString = defaults.string(forKey: Keys.homePageURL) ?? "https://www.bing.com"
        alwaysRequestDesktopSite = defaults.object(forKey: Keys.alwaysDesktopSite) as? Bool ?? false
        blockPopups = defaults.object(forKey: Keys.blockPopups) as? Bool ?? true
    }
}
