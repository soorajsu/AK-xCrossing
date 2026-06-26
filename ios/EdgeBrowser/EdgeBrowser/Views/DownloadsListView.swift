import SwiftUI

struct DownloadsListView: View {
    @ObservedObject var downloadManager: DownloadManager
    @Environment(\.dismiss) private var dismiss
    @State private var shareURL: URL?

    private static let byteFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter
    }()

    var body: some View {
        NavigationStack {
            List {
                if downloadManager.downloads.isEmpty {
                    EmptyStateView(systemImage: "arrow.down.circle", title: "No Downloads", message: "Files you download will show up here.")
                } else {
                    ForEach(downloadManager.downloads) { item in
                        Button {
                            if item.state == .completed {
                                shareURL = downloadManager.localFileURL(for: item)
                            }
                        } label: {
                            HStack {
                                Image(systemName: iconName(for: item))
                                    .foregroundStyle(.accentColor)
                                    .frame(width: 28)
                                VStack(alignment: .leading) {
                                    Text(item.fileName).foregroundStyle(.primary).lineLimit(1)
                                    if item.state == .inProgress {
                                        ProgressView(value: item.progress)
                                    } else {
                                        Text(statusText(for: item)).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { downloadManager.downloads[$0] }.forEach(downloadManager.delete)
                    }
                }
            }
            .navigationTitle("Downloads")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Clear", role: .destructive) { downloadManager.clearAll() }
                        .disabled(downloadManager.downloads.isEmpty)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $shareURL) { url in
                ShareSheet(items: [url])
            }
        }
    }

    private func iconName(for item: DownloadItem) -> String {
        switch item.state {
        case .inProgress: return "arrow.down.circle"
        case .completed: return "doc.fill"
        case .failed: return "exclamationmark.triangle.fill"
        }
    }

    private func statusText(for item: DownloadItem) -> String {
        switch item.state {
        case .inProgress: return "Downloading…"
        case .completed: return Self.byteFormatter.string(fromByteCount: item.totalBytes)
        case .failed: return "Failed"
        }
    }
}

extension URL: Identifiable {
    public var id: String { absoluteString }
}
