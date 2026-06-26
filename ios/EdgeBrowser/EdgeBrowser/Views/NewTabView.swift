import SwiftUI

struct NewTabView: View {
    @ObservedObject var bookmarkStore: BookmarkStore
    let isPrivate: Bool
    var onSubmitQuery: (String) -> Void
    var onSelectFavorite: (URL) -> Void

    @State private var query: String = ""

    private let columns = [GridItem(.adaptive(minimum: 80, maximum: 100), spacing: 16)]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer(minLength: 40)

                Image(systemName: isPrivate ? "eyeglasses" : "globe")
                    .font(.system(size: 44))
                    .foregroundStyle(isPrivate ? .purple : .accentColor)

                Text(isPrivate ? "InPrivate Tab" : "New Tab")
                    .font(.title2.bold())

                if isPrivate {
                    Text("Browsing history, cookies, and site data won't be saved on this device after you close all InPrivate tabs.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search the web", text: $query, onCommit: {
                        onSubmitQuery(query)
                        query = ""
                    })
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                }
                .padding(12)
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 24)

                if !isPrivate && !bookmarkStore.bookmarks.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Favorites")
                            .font(.headline)
                            .padding(.horizontal, 24)

                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(bookmarkStore.bookmarks.prefix(8)) { bookmark in
                                if let url = bookmark.url {
                                    Button {
                                        onSelectFavorite(url)
                                    } label: {
                                        VStack(spacing: 6) {
                                            Circle()
                                                .fill(Color(uiColor: .systemGray5))
                                                .frame(width: 48, height: 48)
                                                .overlay(Text(String(bookmark.title.prefix(1)).uppercased()).font(.headline))
                                            Text(bookmark.title)
                                                .font(.caption2)
                                                .lineLimit(1)
                                                .foregroundStyle(.primary)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                }

                Spacer(minLength: 40)
            }
        }
    }
}
