import Foundation

/// Minimal JSON-file persistence for small collections (bookmarks, history, downloads, tabs).
/// The browser's data volumes don't warrant Core Data; a flat JSON file per collection keeps
/// the storage layer easy to reason about and inspect.
struct JSONFileStore<T: Codable> {
    private let fileURL: URL

    init(fileName: String) {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        if !FileManager.default.fileExists(atPath: directory.path) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        fileURL = directory.appendingPathComponent(fileName)
    }

    func load(default defaultValue: T) -> T {
        guard let data = try? Data(contentsOf: fileURL) else { return defaultValue }
        return (try? JSONDecoder().decode(T.self, from: data)) ?? defaultValue
    }

    func save(_ value: T) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

extension URL {
    static var downloadsDirectory: URL {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Downloads", isDirectory: true)
        if !FileManager.default.fileExists(atPath: directory.path) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }
}
