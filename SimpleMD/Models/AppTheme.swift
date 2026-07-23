import Foundation
import SwiftUI
import Combine

/// Predefined app themes for the preview and editor.
struct AppTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let previewBg: String       // CSS color for light mode
    let previewBgDark: String   // CSS color for dark mode
    let previewText: String
    let previewTextDark: String
    let editorBg: NSColor
    let editorText: NSColor

    static let themes: [AppTheme] = [
        AppTheme(id: "default", name: "Padrão",
                 previewBg: "#ffffff", previewBgDark: "#1c1c1e",
                 previewText: "#1d1d1f", previewTextDark: "#f5f5f7",
                 editorBg: .textBackgroundColor, editorText: .textColor),
        AppTheme(id: "sepia", name: "Sépia",
                 previewBg: "#f8f1e3", previewBgDark: "#2c2520",
                 previewText: "#433422", previewTextDark: "#e8dcc8",
                 editorBg: NSColor(red: 0.97, green: 0.94, blue: 0.89, alpha: 1),
                 editorText: NSColor(red: 0.26, green: 0.2, blue: 0.13, alpha: 1)),
        AppTheme(id: "solarized", name: "Solarized",
                 previewBg: "#fdf6e3", previewBgDark: "#002b36",
                 previewText: "#657b83", previewTextDark: "#93a1a1",
                 editorBg: NSColor(red: 0.99, green: 0.96, blue: 0.89, alpha: 1),
                 editorText: NSColor(red: 0.4, green: 0.48, blue: 0.51, alpha: 1)),
        AppTheme(id: "dracula", name: "Dracula",
                 previewBg: "#282a36", previewBgDark: "#282a36",
                 previewText: "#f8f8f2", previewTextDark: "#f8f8f2",
                 editorBg: NSColor(red: 0.16, green: 0.16, blue: 0.21, alpha: 1),
                 editorText: NSColor(red: 0.97, green: 0.97, blue: 0.95, alpha: 1)),
        AppTheme(id: "nord", name: "Nord",
                 previewBg: "#eceff4", previewBgDark: "#2e3440",
                 previewText: "#2e3440", previewTextDark: "#d8dee9",
                 editorBg: NSColor(red: 0.93, green: 0.94, blue: 0.96, alpha: 1),
                 editorText: NSColor(red: 0.18, green: 0.2, blue: 0.25, alpha: 1)),
    ]

    static func find(_ id: String) -> AppTheme {
        themes.first { $0.id == id } ?? themes[0]
    }
}

/// Tag for organizing files.
struct FileTag: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var name: String
    var colorHex: String

    init(name: String, colorHex: String = "#007AFF") {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
    }

    var color: Color {
        Color(hex: colorHex)
    }
}

/// Manages tags with persistence.
final class TagsManager: ObservableObject {
    static let shared = TagsManager()

    private static let tagsKey = "com.simplemd.tags"
    private static let fileTagsKey = "com.simplemd.fileTags"
    private let defaults: UserDefaults

    @Published var tags: [FileTag] = []
    @Published var fileTags: [String: [UUID]] = [:] // path -> tag IDs

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadData()
    }

    func createTag(name: String, colorHex: String) {
        let tag = FileTag(name: name, colorHex: colorHex)
        tags.append(tag)
        saveData()
    }

    func deleteTag(_ id: UUID) {
        tags.removeAll { $0.id == id }
        for key in fileTags.keys {
            fileTags[key]?.removeAll { $0 == id }
        }
        saveData()
    }

    func addTag(_ tagId: UUID, to url: URL) {
        let path = url.path
        if fileTags[path] == nil { fileTags[path] = [] }
        guard !(fileTags[path]?.contains(tagId) ?? false) else { return }
        fileTags[path]?.append(tagId)
        saveData()
    }

    func removeTag(_ tagId: UUID, from url: URL) {
        fileTags[url.path]?.removeAll { $0 == tagId }
        saveData()
    }

    func tags(for url: URL) -> [FileTag] {
        let ids = fileTags[url.path] ?? []
        return tags.filter { ids.contains($0.id) }
    }

    private func loadData() {
        if let data = defaults.data(forKey: Self.tagsKey),
           let decoded = try? JSONDecoder().decode([FileTag].self, from: data) {
            tags = decoded
        }
        if let data = defaults.data(forKey: Self.fileTagsKey),
           let decoded = try? JSONDecoder().decode([String: [UUID]].self, from: data) {
            fileTags = decoded
        }
    }

    private func saveData() {
        if let data = try? JSONEncoder().encode(tags) { defaults.set(data, forKey: Self.tagsKey) }
        if let data = try? JSONEncoder().encode(fileTags) { defaults.set(data, forKey: Self.fileTagsKey) }
    }
}

// MARK: - Color Hex Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
