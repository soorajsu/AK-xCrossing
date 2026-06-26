import Foundation

enum DownloadState: String, Codable {
    case inProgress
    case completed
    case failed
}

struct DownloadItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var fileName: String
    var sourceURLString: String
    var localFileName: String
    var totalBytes: Int64 = 0
    var bytesWritten: Int64 = 0
    var state: DownloadState = .inProgress
    var dateAdded: Date = Date()

    var progress: Double {
        guard totalBytes > 0 else { return 0 }
        return Double(bytesWritten) / Double(totalBytes)
    }
}
