import Foundation

/// Manages Security-Scoped Bookmarks for sandboxed file access persistence.
final class BookmarkManager {

    static let shared = BookmarkManager()

    private let defaults = UserDefaults.standard

    private init() {}

    // MARK: - Bookmark Persistence

    func saveBookmark(for url: URL, key: String) {
        do {
            let bookmarkData = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            var bookmarks = loadAllBookmarks(forKey: key)
            bookmarks[url.path] = bookmarkData
            defaults.set(try? JSONEncoder().encode(bookmarks), forKey: key)
        } catch {
            print("BookmarkManager: Failed to save bookmark for \(url.path): \(error)")
        }
    }

    func removeBookmark(for url: URL, key: String) {
        var bookmarks = loadAllBookmarks(forKey: key)
        bookmarks.removeValue(forKey: url.path)
        defaults.set(try? JSONEncoder().encode(bookmarks), forKey: key)
    }

    func resolveBookmark(for path: String, key: String) -> URL? {
        let bookmarks = loadAllBookmarks(forKey: key)
        guard let data = bookmarks[path] else { return nil }

        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: data,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            if isStale {
                saveBookmark(for: url, key: key)
            }
            return url
        } catch {
            print("BookmarkManager: Failed to resolve bookmark for \(path): \(error)")
            return nil
        }
    }

    // MARK: - Internal

    private func loadAllBookmarks(forKey key: String) -> [String: Data] {
        guard let data = defaults.data(forKey: key),
              let bookmarks = try? JSONDecoder().decode([String: Data].self, from: data) else {
            return [:]
        }
        return bookmarks
    }
}
