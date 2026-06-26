import Foundation

final class BookmarkStore: ObservableObject {
    static let shared = BookmarkStore()

    @Published private(set) var bookmarks: [Bookmark] = []

    private let store = JSONFileStore<[Bookmark]>(fileName: "bookmarks.json")

    init() {
        bookmarks = store.load(default: [])
    }

    func isBookmarked(_ url: URL) -> Bool {
        bookmarks.contains { $0.urlString == url.absoluteString }
    }

    func toggle(title: String, url: URL) {
        if let index = bookmarks.firstIndex(where: { $0.urlString == url.absoluteString }) {
            bookmarks.remove(at: index)
        } else {
            bookmarks.insert(Bookmark(title: title, urlString: url.absoluteString), at: 0)
        }
        persist()
    }

    func remove(at offsets: IndexSet) {
        bookmarks.remove(atOffsets: offsets)
        persist()
    }

    func remove(_ bookmark: Bookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
        persist()
    }

    private func persist() {
        store.save(bookmarks)
    }
}
