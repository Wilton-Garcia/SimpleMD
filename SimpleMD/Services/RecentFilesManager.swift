import Foundation

/// Manages the list of recently opened Markdown files.
final class RecentFilesManager {

    static let shared = RecentFilesManager()

    private static let storageKey = "com.simplemd.recentFiles"
    private static let bookmarkKey = "com.simplemd.recentBookmarks"
    private let maxRecentFiles = 10

    private let defaults: UserDefaults
    private let bookmarkManager: BookmarkManager

    init(defaults: UserDefaults = .standard, bookmarkManager: BookmarkManager = .shared) {
        self.defaults = defaults
        self.bookmarkManager = bookmarkManager
    }

    /// All recent file URLs, most recent first.
    var recentFiles: [URL] {
        let paths = defaults.stringArray(forKey: Self.storageKey) ?? []
        return paths.compactMap { path in
            if let url = bookmarkManager.resolveBookmark(for: path, key: Self.bookmarkKey) {
                return url
            }
            let url = URL(fileURLWithPath: path)
            return FileManager.default.fileExists(atPath: path) ? url : nil
        }
    }

    /// Adds a file URL to the top of the recent list.
    func addRecentFile(_ url: URL) {
        var paths = defaults.stringArray(forKey: Self.storageKey) ?? []
        let path = url.path

        // Remove if already present, then insert at the top
        paths.removeAll { $0 == path }
        paths.insert(path, at: 0)

        // Trim to max size
        if paths.count > maxRecentFiles {
            let removedPaths = Array(paths[maxRecentFiles...])
            paths = Array(paths.prefix(maxRecentFiles))
            for removedPath in removedPaths {
                bookmarkManager.removeBookmark(
                    for: URL(fileURLWithPath: removedPath),
                    key: Self.bookmarkKey
                )
            }
        }

        defaults.set(paths, forKey: Self.storageKey)
        bookmarkManager.saveBookmark(for: url, key: Self.bookmarkKey)
    }

    /// Removes a specific file from recents.
    func removeRecentFile(_ url: URL) {
        var paths = defaults.stringArray(forKey: Self.storageKey) ?? []
        paths.removeAll { $0 == url.path }
        defaults.set(paths, forKey: Self.storageKey)
        bookmarkManager.removeBookmark(for: url, key: Self.bookmarkKey)
    }

    /// Clears all recent files.
    func clearRecents() {
        defaults.removeObject(forKey: Self.storageKey)
        defaults.removeObject(forKey: Self.bookmarkKey)
    }

    /// Number of recent files stored.
    var count: Int {
        (defaults.stringArray(forKey: Self.storageKey) ?? []).count
    }
}
