import Foundation
import WebKit
import Combine

/// Drives WKWebView's native download flow (WKDownloadDelegate) and tracks progress for the
/// Downloads UI. One shared instance backs every tab's downloads.
final class DownloadManager: NSObject, ObservableObject, WKDownloadDelegate {
    static let shared = DownloadManager()

    @Published private(set) var downloads: [DownloadItem] = []

    private let store = JSONFileStore<[DownloadItem]>(fileName: "downloads.json")
    private var progressObservations: [UUID: NSKeyValueObservation] = [:]
    private var downloadIDsByObject: [ObjectIdentifier: UUID] = [:]

    override init() {
        super.init()
        downloads = store.load(default: [])
    }

    func beginDownload(_ download: WKDownload, suggestedFileName: String? = nil) {
        let id = UUID()
        let fileName = suggestedFileName ?? "Download"
        let item = DownloadItem(
            id: id,
            fileName: fileName,
            sourceURLString: download.originalRequest?.url?.absoluteString ?? "",
            localFileName: "\(id.uuidString)-\(fileName)"
        )
        downloads.insert(item, at: 0)
        persist()
        downloadIDsByObject[ObjectIdentifier(download)] = id
        download.delegate = self

        let observation = download.progress.observe(\.fractionCompleted, options: [.new]) { [weak self] progress, _ in
            DispatchQueue.main.async {
                self?.updateProgress(id: id, fraction: progress.fractionCompleted, totalUnitCount: progress.totalUnitCount, completedUnitCount: progress.completedUnitCount)
            }
        }
        progressObservations[id] = observation
    }

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        guard let id = downloadIDsByObject[ObjectIdentifier(download)] else {
            completionHandler(nil)
            return
        }
        let destination = URL.downloadsDirectory.appendingPathComponent("\(id.uuidString)-\(suggestedFilename)")
        if let index = downloads.firstIndex(where: { $0.id == id }) {
            downloads[index].fileName = suggestedFilename
            downloads[index].localFileName = destination.lastPathComponent
            downloads[index].totalBytes = response.expectedContentLength
            persist()
        }
        completionHandler(destination)
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let id = downloadIDsByObject[ObjectIdentifier(download)] else { return }
        setState(id: id, state: .completed)
        cleanup(download)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        guard let id = downloadIDsByObject[ObjectIdentifier(download)] else { return }
        setState(id: id, state: .failed)
        cleanup(download)
    }

    func localFileURL(for item: DownloadItem) -> URL {
        URL.downloadsDirectory.appendingPathComponent(item.localFileName)
    }

    func delete(_ item: DownloadItem) {
        try? FileManager.default.removeItem(at: localFileURL(for: item))
        downloads.removeAll { $0.id == item.id }
        persist()
    }

    func clearAll() {
        for item in downloads {
            try? FileManager.default.removeItem(at: localFileURL(for: item))
        }
        downloads.removeAll()
        persist()
    }

    private func updateProgress(id: UUID, fraction: Double, totalUnitCount: Int64, completedUnitCount: Int64) {
        guard let index = downloads.firstIndex(where: { $0.id == id }) else { return }
        downloads[index].totalBytes = totalUnitCount
        downloads[index].bytesWritten = completedUnitCount
        persist()
    }

    private func setState(id: UUID, state: DownloadState) {
        guard let index = downloads.firstIndex(where: { $0.id == id }) else { return }
        downloads[index].state = state
        if state == .completed {
            downloads[index].bytesWritten = downloads[index].totalBytes
        }
        persist()
    }

    private func cleanup(_ download: WKDownload) {
        let key = ObjectIdentifier(download)
        if let id = downloadIDsByObject[key] {
            progressObservations[id]?.invalidate()
            progressObservations[id] = nil
        }
        downloadIDsByObject[key] = nil
    }

    private func persist() {
        store.save(downloads)
    }
}
