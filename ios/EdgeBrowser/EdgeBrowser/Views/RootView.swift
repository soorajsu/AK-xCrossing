import SwiftUI

struct RootView: View {
    @StateObject private var tabManager = TabManager()
    @ObservedObject private var settings = BrowserSettings.shared

    var body: some View {
        BrowserScreen(tabManager: tabManager)
            .preferredColorScheme(settings.appearance.colorScheme)
    }
}
