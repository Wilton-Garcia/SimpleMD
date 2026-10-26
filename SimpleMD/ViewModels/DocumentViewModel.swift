import Foundation
import Combine
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class DocumentViewModel: ObservableObject {

    // MARK: - Published State

    @Published var tabs: [DocumentTab] = []
    @Published var activeTabId: UUID?
    @Published var recentFiles: [URL] = []
    @Published var favoriteFiles: [URL] = []
    @Published var errorMessage: String?
    @Published var isShowingError = false
    @Published var zoomLevel: CGFloat = 1.0
    @Published var isShowingOutline: Bool = false
    @Published var isAutoSaveEnabled: Bool = true
    @Published var isScrollSynced: Bool = true
    @Published var cursorLine: Int = 1
    @Published var cursorColumn: Int = 1
    @Published var sidebarSearchText: String = ""

    // MARK: - Dependencies

    private let recentFilesManager: RecentFilesManager
    private let favoritesManager: FavoritesManager
    private var autoSaveCancellable: AnyCancellable?

    // MARK: - Computed (Active Tab)

    var activeTab: DocumentTab? {
        guard let id = activeTabId else { return nil }
        return tabs.first { $0.id == id }
    }

    var hasOpenDocument: Bool { activeTab != nil }

    var currentFileName: String {
        activeTab?.name ?? "SimpleMD"
    }

    var isCurrentFileFavorite: Bool {
        guard let url = activeTab?.url else { return false }
        return favoritesManager.isFavorite(url)
    }

    var hasUnsavedChanges: Bool {
        activeTab?.hasUnsavedChanges ?? false
    }

    var isEditing: Bool {
        activeTab?.isEditing ?? false
    }

    var editableContent: String {
        get { activeTab?.editableContent ?? "" }
        set {
            guard let id = activeTabId,
                  let index = tabs.firstIndex(where: { $0.id == id }) else { return }
            tabs[index].editableContent = newValue
        }
    }

    // MARK: - Word/Char/Line Count

    var wordCount: Int {
        let text = editableContent
        guard !text.isEmpty else { return 0 }
        let words = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        return words.count
    }

    var charCount: Int { editableContent.count }

    var lineCount: Int {
        guard !editableContent.isEmpty else { return 0 }
        return editableContent.components(separatedBy: "\n").count
    }

    // MARK: - Outline

    var outline: [OutlineItem] {
        OutlineItem.parse(from: editableContent)
    }

    // MARK: - Zoom

    var editorFontSize: CGFloat { 14 * zoomLevel }

    // MARK: - Sidebar Filtered Lists

    var filteredFavorites: [URL] {
        guard !sidebarSearchText.isEmpty else { return favoriteFiles }
        return favoriteFiles.filter {
            $0.lastPathComponent.localizedCaseInsensitiveContains(sidebarSearchText)
        }
    }

    var filteredRecents: [URL] {
        guard !sidebarSearchText.isEmpty else { return recentFiles }
        return recentFiles.filter {
            $0.lastPathComponent.localizedCaseInsensitiveContains(sidebarSearchText)
        }
    }

    // MARK: - Init

    init(
        recentFilesManager: RecentFilesManager = .shared,
        favoritesManager: FavoritesManager = .shared
    ) {
        self.recentFilesManager = recentFilesManager
        self.favoritesManager = favoritesManager
        refreshLists()
        startAutoSave()
    }

    // MARK: - File Operations

    func newFile() {
        let panel = NSSavePanel()
        panel.title = String(localized: "Novo Arquivo Markdown")
        panel.allowedContentTypes = [.init(filenameExtension: "md")!].compactMap { $0 }
        panel.nameFieldStringValue = String(localized: "Sem Título.md")
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            try "".write(to: url, atomically: true, encoding: .utf8)
            Task { await loadDocument(from: url) }
            // Enter edit mode for new files
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.toggleEditing()
            }
        } catch {
            errorMessage = String(localized: "Não foi possível criar o arquivo: \(error.localizedDescription)")
            isShowingError = true
        }
    }

    func openFile() {
        let panel = NSOpenPanel()
        panel.title = String(localized: "Abrir Arquivo Markdown")
        panel.allowedContentTypes = [.init(filenameExtension: "md")!, .init(filenameExtension: "markdown")!].compactMap { $0 }
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            Task { await loadDocument(from: url) }
        }
    }

    func loadDocument(from url: URL) async {
        if let existing = tabs.first(where: { $0.url.path == url.path }) {
            activeTabId = existing.id
            return
        }

        let accessing = url.startAccessingSecurityScopedResource()
        // Also access parent directory for images/resources
        let parentURL = url.deletingLastPathComponent()
        let parentAccessing = parentURL.startAccessingSecurityScopedResource()

        do {
            let content = try String(contentsOf: url, encoding: .utf8)
            let document = MarkdownDocument(url: url, content: content)
            let tab = DocumentTab(document: document)
            tabs.append(tab)
            activeTabId = tab.id
            recentFilesManager.addRecentFile(url)
            // Save bookmark for parent directory (for image access)
            BookmarkManager.shared.saveBookmark(for: parentURL, key: "com.simplemd.dirBookmarks")
            refreshLists()
            errorMessage = nil
        } catch {
            errorMessage = String(localized: "Não foi possível abrir o arquivo: \(error.localizedDescription)")
            isShowingError = true
        }

        // Stop file access but keep directory access alive for rendering
        if accessing { url.stopAccessingSecurityScopedResource() }
        // Note: parentAccessing kept alive intentionally for image loading
        _ = parentAccessing
    }

    // MARK: - Tab Management

    func selectTab(_ id: UUID) {
        activeTabId = id
    }

    func closeTab(_ id: UUID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs.remove(at: index)
        if activeTabId == id {
            if tabs.isEmpty {
                activeTabId = nil
            } else {
                let newIndex = min(index, tabs.count - 1)
                activeTabId = tabs[newIndex].id
            }
        }
    }

    func closeCurrentTab() {
        guard let id = activeTabId else { return }
        closeTab(id)
    }

    // MARK: - Editing

    func toggleEditing() {
        guard let id = activeTabId,
              let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs[index].isEditing.toggle()
    }

    func saveFile() {
        guard let id = activeTabId,
              let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        saveTab(at: index)
    }

    func saveFileAs() {
        guard let id = activeTabId,
              let index = tabs.firstIndex(where: { $0.id == id }) else { return }

        let tab = tabs[index]
        let panel = NSSavePanel()
        panel.title = String(localized: "Salvar Como")
        panel.allowedContentTypes = [.init(filenameExtension: "md")!].compactMap { $0 }
        panel.nameFieldStringValue = tab.url.lastPathComponent
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let newURL = panel.url else { return }

        do {
            try tab.editableContent.write(to: newURL, atomically: true, encoding: .utf8)
            let document = MarkdownDocument(url: newURL, content: tab.editableContent)
            var newTab = DocumentTab(document: document)
            newTab.isEditing = tab.isEditing
            tabs[index] = newTab
            activeTabId = newTab.id
            recentFilesManager.addRecentFile(newURL)
            refreshLists()
        } catch {
            errorMessage = String(localized: "Não foi possível salvar: \(error.localizedDescription)")
            isShowingError = true
        }
    }

    func renameFile() {
        guard let id = activeTabId,
              let index = tabs.firstIndex(where: { $0.id == id }) else { return }

        let tab = tabs[index]
        let oldURL = tab.url
        let panel = NSSavePanel()
        panel.title = String(localized: "Renomear")
        panel.allowedContentTypes = [.init(filenameExtension: "md")!].compactMap { $0 }
        panel.nameFieldStringValue = oldURL.lastPathComponent
        panel.directoryURL = oldURL.deletingLastPathComponent()
        panel.canCreateDirectories = false

        guard panel.runModal() == .OK, let newURL = panel.url else { return }

        let accessing = oldURL.startAccessingSecurityScopedResource()
        defer { if accessing { oldURL.stopAccessingSecurityScopedResource() } }

        do {
            try FileManager.default.moveItem(at: oldURL, to: newURL)
            let document = MarkdownDocument(url: newURL, content: tab.editableContent)
            var newTab = DocumentTab(document: document)
            newTab.isEditing = tab.isEditing
            tabs[index] = newTab
            activeTabId = newTab.id

            if favoritesManager.isFavorite(oldURL) {
                favoritesManager.removeFavorite(oldURL)
                favoritesManager.addFavorite(newURL)
            }
            recentFilesManager.removeRecentFile(oldURL)
            recentFilesManager.addRecentFile(newURL)
            refreshLists()
        } catch {
            errorMessage = String(localized: "Não foi possível renomear: \(error.localizedDescription)")
            isShowingError = true
        }
    }

    // MARK: - Export & Print

    func exportPDF() {
        guard hasOpenDocument else { return }
        PDFExporter.exportPDF(
            markdown: editableContent,
            suggestedName: currentFileName,
            baseURL: activeTab?.url.deletingLastPathComponent()
        )
    }

    func printDocument() {
        NotificationCenter.default.post(name: .printDocumentRequest, object: nil)
    }

    func copyAsHTML() {
        let html = MarkdownRenderer.render(markdown: editableContent, zoom: 1.0)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(html, forType: .html)
    }

    func shareDocument() {
        guard let url = activeTab?.url else { return }
        let picker = NSSharingServicePicker(items: [url])
        if let window = NSApp.keyWindow, let contentView = window.contentView {
            picker.show(relativeTo: .zero, of: contentView, preferredEdge: .minY)
        }
    }

    func openFromURL() {
        let alert = NSAlert()
        alert.messageText = String(localized: "Abrir URL de Markdown")
        alert.informativeText = String(localized: "Cole a URL de um arquivo .md (raw)")
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: String(localized: "Cancelar"))
        let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 400, height: 24))
        input.placeholderString = "https://raw.githubusercontent.com/..."
        alert.accessoryView = input
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let urlString = input.stringValue.trimmingCharacters(in: .whitespaces)
        guard let url = URL(string: urlString) else { return }

        Task {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                guard let content = String(data: data, encoding: .utf8) else { return }
                let name = url.lastPathComponent.isEmpty ? "Remote" : url.deletingPathExtension().lastPathComponent
                let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).md")
                try content.write(to: tempFile, atomically: true, encoding: .utf8)
                await loadDocument(from: tempFile)
            } catch {
                errorMessage = String(localized: "Não foi possível baixar: \(error.localizedDescription)")
                isShowingError = true
            }
        }
    }

    // MARK: - Statistics

    var readingTimeMinutes: Int {
        max(1, wordCount / 200)
    }

    var paragraphCount: Int {
        editableContent.components(separatedBy: "\n\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count
    }

    // MARK: - Theme

    @Published var currentThemeId: String = UserDefaults.standard.string(forKey: "appTheme") ?? "default"

    var currentTheme: AppTheme { AppTheme.find(currentThemeId) }

    func setTheme(_ id: String) {
        currentThemeId = id
        UserDefaults.standard.set(id, forKey: "appTheme")
    }

    // MARK: - Focus Mode

    @Published var isFocusMode: Bool = false
    @Published var isShowingSlides: Bool = false
    @Published var isShowingMindMap: Bool = false
    @Published var isShowingDiff: Bool = false
    @Published var diffContent: String = ""

    func toggleFocusMode() {
        isFocusMode.toggle()
    }

    // MARK: - Generate TOC

    func generateTOC() {
        let items = OutlineItem.parse(from: editableContent)
        guard !items.isEmpty else { return }

        var toc = "## Índice\n\n"
        for item in items {
            let indent = String(repeating: "  ", count: item.level - 1)
            toc += "\(indent)- [\(item.title)](#\(item.anchor))\n"
        }
        toc += "\n"

        // Insert at cursor or at the top
        editableContent = toc + editableContent
    }

    // MARK: - Regex Replace

    func regexReplace(pattern: String, replacement: String, isRegex: Bool) {
        if isRegex {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
            let range = NSRange(editableContent.startIndex..., in: editableContent)
            editableContent = regex.stringByReplacingMatches(
                in: editableContent, range: range, withTemplate: replacement
            )
        } else {
            editableContent = editableContent.replacingOccurrences(of: pattern, with: replacement)
        }
    }

    // MARK: - Diff Viewer

    func openDiffViewer() {
        let panel = NSOpenPanel()
        panel.title = String(localized: "Selecionar arquivo para comparar")
        panel.allowedContentTypes = [.init(filenameExtension: "md")!].compactMap { $0 }
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            diffContent = try String(contentsOf: url, encoding: .utf8)
            isShowingDiff = true
        } catch {
            errorMessage = String(localized: "Não foi possível ler o arquivo: \(error.localizedDescription)")
            isShowingError = true
        }
    }

    // MARK: - Slides

    var slides: [String] {
        // Split by --- on its own line (with blank lines around it)
        let pattern = #"\n---\n"#
        let parts = editableContent.components(separatedBy: "\n---\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return parts.isEmpty ? [editableContent] : parts
    }

    func showSlides() {
        isShowingSlides = true
    }

    // MARK: - Mind Map

    func showMindMap() {
        isShowingMindMap = true
    }

    // MARK: - Zoom

    func zoomIn() {
        zoomLevel = min(zoomLevel + 0.1, 2.0)
    }

    func zoomOut() {
        zoomLevel = max(zoomLevel - 0.1, 0.6)
    }

    func resetZoom() {
        zoomLevel = 1.0
    }

    // MARK: - Formatting (sends command to editor)

    func insertFormatting(_ type: String) {
        NotificationCenter.default.post(name: .insertFormatting, object: type)
    }

    // MARK: - Auto-Save

    func startAutoSave() {
        autoSaveCancellable = Timer.publish(every: 30, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.autoSaveAllTabs()
            }
    }

    func toggleAutoSave() {
        isAutoSaveEnabled.toggle()
        if isAutoSaveEnabled {
            startAutoSave()
        } else {
            autoSaveCancellable?.cancel()
            autoSaveCancellable = nil
        }
    }

    private func autoSaveAllTabs() {
        guard isAutoSaveEnabled else { return }
        for (index, tab) in tabs.enumerated() where tab.hasUnsavedChanges {
            saveTab(at: index)
        }
    }

    private func saveTab(at index: Int) {
        let tab = tabs[index]
        let url = tab.url
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        do {
            try tab.editableContent.write(to: url, atomically: true, encoding: .utf8)
            let updated = MarkdownDocument(url: url, content: tab.editableContent)
            var newTab = DocumentTab(document: updated)
            newTab.isEditing = tab.isEditing
            tabs[index] = newTab
            if activeTabId == tab.id {
                activeTabId = newTab.id
            }
        } catch {
            errorMessage = String(localized: "Não foi possível salvar: \(error.localizedDescription)")
            isShowingError = true
        }
    }

    // MARK: - Favorites

    func toggleFavorite() {
        guard let url = activeTab?.url else { return }
        favoritesManager.toggleFavorite(url)
        refreshLists()
    }

    func isFavorite(_ url: URL) -> Bool {
        favoritesManager.isFavorite(url)
    }

    // MARK: - Recents

    func clearRecents() {
        recentFilesManager.clearRecents()
        refreshLists()
    }

    func removeRecent(_ url: URL) {
        recentFilesManager.removeRecentFile(url)
        refreshLists()
    }

    // MARK: - Helpers

    func refreshLists() {
        recentFiles = recentFilesManager.recentFiles
        favoriteFiles = favoritesManager.favorites
    }
}
