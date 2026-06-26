import SwiftUI

struct TabSwitcherView: View {
    @ObservedObject var tabManager: TabManager
    var onSelect: (BrowserTab) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showingPrivateTabs = false

    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 12)]

    private var visibleTabs: [BrowserTab] {
        tabManager.tabs.filter { $0.isPrivate == showingPrivateTabs }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Mode", selection: $showingPrivateTabs) {
                    Text("Tabs (\(tabManager.tabs.filter { !$0.isPrivate }.count))").tag(false)
                    Text("InPrivate (\(tabManager.tabs.filter { $0.isPrivate }.count))").tag(true)
                }
                .pickerStyle(.segmented)
                .padding()

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(visibleTabs) { tab in
                            TabGridCell(
                                tab: tab,
                                isActive: tab.id == tabManager.activeTabID,
                                onSelect: {
                                    tabManager.select(tab)
                                    dismiss()
                                    onSelect(tab)
                                },
                                onClose: {
                                    tabManager.close(tab)
                                }
                            )
                            .frame(height: 170)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle(showingPrivateTabs ? "InPrivate Tabs" : "Tabs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        let tab = tabManager.newTab(isPrivate: showingPrivateTabs, makeActive: true)
                        dismiss()
                        onSelect(tab)
                    } label: {
                        Image(systemName: "plus")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
