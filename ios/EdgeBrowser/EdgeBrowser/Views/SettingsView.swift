import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: BrowserSettings
    @ObservedObject var historyStore: HistoryStore
    @ObservedObject var bookmarkStore: BookmarkStore
    @ObservedObject var downloadManager: DownloadManager
    var onClearWebsiteData: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showingClearDataConfirmation = false
    @State private var homePageText: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Search") {
                    Picker("Search engine", selection: Binding(
                        get: { settings.searchEngine },
                        set: { settings.searchEngine = $0 }
                    )) {
                        ForEach(SearchEngine.allCases) { engine in
                            Text(engine.displayName).tag(engine)
                        }
                    }
                }

                Section("Appearance") {
                    Picker("Theme", selection: Binding(
                        get: { settings.appearance },
                        set: { settings.appearance = $0 }
                    )) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Home Page") {
                    TextField("https://www.bing.com", text: $homePageText)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onAppear { homePageText = settings.homePageURLString }
                        .onSubmit { settings.homePageURLString = normalizedHomePage(homePageText) }
                }

                Section {
                    Picker("Tracking prevention", selection: Binding(
                        get: { settings.trackingPrevention },
                        set: { settings.trackingPrevention = $0 }
                    )) {
                        ForEach(TrackingPreventionLevel.allCases) { level in
                            Text(level.displayName).tag(level)
                        }
                    }
                    Text(settings.trackingPrevention.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Toggle("Block pop-ups", isOn: $settings.blockPopups)
                } header: {
                    Text("Privacy")
                } footer: {
                    Text("Tracking prevention blocks known trackers from loading on the pages you visit.")
                }

                Section("Browsing") {
                    Toggle("Always request desktop site", isOn: $settings.alwaysRequestDesktopSite)
                }

                Section {
                    HStack {
                        Text("Favorites")
                        Spacer()
                        Text("\(bookmarkStore.bookmarks.count)").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("History entries")
                        Spacer()
                        Text("\(historyStore.entries.count)").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Downloads")
                        Spacer()
                        Text("\(downloadManager.downloads.count)").foregroundStyle(.secondary)
                    }
                    Button("Clear Browsing Data…", role: .destructive) {
                        showingClearDataConfirmation = true
                    }
                } header: {
                    Text("Clear Browsing Data")
                }

                Section {
                    LabeledContent("Version", value: "1.0")
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Clear browsing data?", isPresented: $showingClearDataConfirmation, titleVisibility: .visible) {
                Button("Clear History, Favorites & Downloads", role: .destructive) {
                    historyStore.clearAll()
                    downloadManager.clearAll()
                    onClearWebsiteData()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func normalizedHomePage(_ text: String) -> String {
        if text.lowercased().hasPrefix("http://") || text.lowercased().hasPrefix("https://") {
            return text
        }
        return "https://\(text)"
    }
}
