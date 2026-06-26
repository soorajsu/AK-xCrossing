import SwiftUI

struct FavoritesListView: View {
    @ObservedObject var bookmarkStore: BookmarkStore
    var onSelect: (URL) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if bookmarkStore.bookmarks.isEmpty {
                    EmptyStateView(systemImage: "star", title: "No Favorites", message: "Tap the star in the address bar to save pages here.")
                } else {
                    ForEach(bookmarkStore.bookmarks) { bookmark in
                        Button {
                            if let url = bookmark.url {
                                dismiss()
                                onSelect(url)
                            }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(bookmark.title).font(.body).foregroundStyle(.primary)
                                Text(bookmark.urlString).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                        }
                    }
                    .onDelete(perform: bookmarkStore.remove)
                }
            }
            .navigationTitle("Favorites")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
