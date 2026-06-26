import SwiftUI

struct HistoryListView: View {
    @ObservedObject var historyStore: HistoryStore
    var onSelect: (URL) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showingClearConfirmation = false

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }()

    var body: some View {
        NavigationStack {
            List {
                if historyStore.entries.isEmpty {
                    EmptyStateView(systemImage: "clock", title: "No History", message: "Pages you visit will show up here.")
                } else {
                    ForEach(historyStore.groupedByDay, id: \.day) { group in
                        Section(Self.dayFormatter.string(from: group.day)) {
                            ForEach(group.entries) { entry in
                                Button {
                                    if let url = entry.url {
                                        dismiss()
                                        onSelect(url)
                                    }
                                } label: {
                                    VStack(alignment: .leading) {
                                        Text(entry.title).foregroundStyle(.primary).lineLimit(1)
                                        Text("\(entry.urlString)  ·  \(Self.timeFormatter.string(from: entry.visitedAt))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                            }
                            .onDelete { offsets in
                                historyStore.remove(at: offsets, in: group.entries)
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Clear", role: .destructive) { showingClearConfirmation = true }
                        .disabled(historyStore.entries.isEmpty)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Clear browsing history?", isPresented: $showingClearConfirmation, titleVisibility: .visible) {
                Button("Clear History", role: .destructive) { historyStore.clearAll() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
