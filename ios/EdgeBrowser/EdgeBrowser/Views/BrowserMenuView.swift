import SwiftUI

struct BrowserMenuView: View {
    @ObservedObject var tab: BrowserTab
    @Environment(\.dismiss) private var dismiss

    var onNewTab: () -> Void
    var onNewPrivateTab: () -> Void
    var onShowFavorites: () -> Void
    var onShowHistory: () -> Void
    var onShowDownloads: () -> Void
    var onShowSettings: () -> Void
    var onFindOnPage: () -> Void
    var onToggleDesktopSite: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    menuRow("plus.square", "New Tab", action: { run(onNewTab) })
                    menuRow("eyeglasses", "New InPrivate Tab", action: { run(onNewPrivateTab) })
                }
                Section {
                    menuRow("star", "Favorites", action: { run(onShowFavorites) })
                    menuRow("clock", "History", action: { run(onShowHistory) })
                    menuRow("arrow.down.circle", "Downloads", action: { run(onShowDownloads) })
                }
                Section {
                    menuRow("magnifyingglass", "Find on Page", enabled: tab.url != nil, action: { run(onFindOnPage) })
                    menuRow("desktopcomputer", tab.isDesktopSite ? "Request Mobile Site" : "Request Desktop Site", enabled: tab.url != nil, action: { run(onToggleDesktopSite) })
                }
                Section {
                    menuRow("gearshape", "Settings", action: { run(onShowSettings) })
                }
            }
            .navigationTitle("Menu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func run(_ action: @escaping () -> Void) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05, execute: action)
    }

    private func menuRow(_ systemImage: String, _ title: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
        }
        .disabled(!enabled)
    }
}
