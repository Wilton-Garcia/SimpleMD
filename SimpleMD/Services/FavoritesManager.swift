import Foundation

/// Manages the list of favorited Markdown files.
final class FavoritesManager {

    static let shared = FavoritesManager()

    private static let storageKey = "com.simplemd.favoriteFiles"
    private static let bookmarkKey = "com.simplemd.favoriteBookmarks"

    private let defaults: UserDefaults
    private let bookmarkManager: BookmarkManager

    init(defaults: UserDefaults = .standard, bookmarkManager: BookmarkManager = .shared) {
        self.defaults = defaults
        self.bookmarkManager = bookmarkManager
    }

    /// All favorite file URLs.
    var favorites: [URL] {
        let paths = defaults.stringArray(forKey: Self.storageKey) ?? []
        return paths.compactMap { path in
            if let url = bookmarkManager.resolveBookmark(for: path, key: Self.bookmarkKey) {
                return url
            }
            let url = URL(fileURLWithPath: path)
            return FileManager.default.fileExists(atPath: path) ? url : nil
        }
    }

    /// Checks if a given URL is in the favorites list.
    func isFavorite(_ url: URL) -> Bool {
        let paths = defaults.stringArray(forKey: Self.storageKey) ?? []
        return paths.contains(url.path)
    }

    /// Adds a file URL to favorites.
    func addFavorite(_ url: URL) {
        var paths = defaults.stringArray(forKey: Self.storageKey) ?? []
        guard !paths.contains(url.path) else { return }
        paths.append(url.path)
        defaults.set(paths, forKey: Self.storageKey)
        bookmarkManager.saveBookmark(for: url, key: Self.bookmarkKey)
    }

    /// Removes a file URL from favorites.
    func removeFavorite(_ url: URL) {
        var paths = defaults.stringArray(forKey: Self.storageKey) ?? []
        paths.removeAll { $0 == url.path }
        defaults.set(paths, forKey: Self.storageKey)
        bookmarkManager.removeBookmark(for: url, key: Self.bookmarkKey)
    }

    /// Toggles the favorite state for a file URL.
    func toggleFavorite(_ url: URL) {
        if isFavorite(url) {
            removeFavorite(url)
        } else {
            addFavorite(url)
        }
    }

    /// Clears all favorites.
    func clearFavorites() {
        defaults.removeObject(forKey: Self.storageKey)
        defaults.removeObject(forKey: Self.bookmarkKey)
    }

    /// Number of favorite files.
    var count: Int {
        (defaults.stringArray(forKey: Self.storageKey) ?? []).count
    }
}
