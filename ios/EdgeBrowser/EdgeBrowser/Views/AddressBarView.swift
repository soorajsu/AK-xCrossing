import SwiftUI

struct AddressBarView: View {
    @ObservedObject var tab: BrowserTab
    @Binding var addressText: String
    @FocusState.Binding var isFocused: Bool
    @ObservedObject var bookmarkStore: BookmarkStore

    var onSubmit: (String) -> Void
    var onReload: () -> Void
    var onStop: () -> Void
    var onToggleReader: () -> Void
    var onToggleBookmark: () -> Void

    private var isBookmarked: Bool {
        guard let url = tab.url else { return false }
        return bookmarkStore.isBookmarked(url)
    }

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                if !isFocused {
                    Image(systemName: tab.url?.scheme == "https" ? "lock.fill" : "info.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                TextField("Search or enter address", text: $addressText, onCommit: {
                    onSubmit(addressText)
                    isFocused = false
                })
                .focused($isFocused)
                .textFieldStyle(.plain)
                .keyboardType(.webSearch)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .lineLimit(1)
                .truncationMode(.tail)
                .onTapGesture {
                    if !isFocused {
                        addressText = tab.url?.absoluteString ?? ""
                    }
                }

                if isFocused && !addressText.isEmpty {
                    Button {
                        addressText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                } else if !isFocused {
                    if tab.isLoading {
                        Button(action: onStop) {
                            Image(systemName: "xmark").font(.caption).foregroundStyle(.secondary)
                        }
                    } else if tab.url != nil {
                        Button(action: onReload) {
                            Image(systemName: "arrow.clockwise").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(uiColor: .systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            if !isFocused && tab.isReaderAvailable {
                Button(action: onToggleReader) {
                    Image(systemName: tab.isReaderActive ? "doc.text.fill" : "doc.text")
                }
                .foregroundStyle(tab.isReaderActive ? Color.accentColor : .secondary)
            }

            if !isFocused && tab.url != nil {
                Button(action: onToggleBookmark) {
                    Image(systemName: isBookmarked ? "star.fill" : "star")
                }
                .foregroundStyle(isBookmarked ? Color.accentColor : .secondary)
            }

            if isFocused {
                Button("Cancel") {
                    isFocused = false
                    addressText = tab.url?.absoluteString ?? ""
                }
                .font(.subheadline)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
    }
}
