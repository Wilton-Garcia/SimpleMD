//
//  SimpleMDTests.swift
//  SimpleMDTests
//
//  Created by T46649 on 22/07/26.
//

import Testing
import Foundation
import PDFKit
@testable import SimpleMD

// MARK: - RecentFilesManager Tests

struct RecentFilesManagerTests {

    private func makeSUT() -> (RecentFilesManager, UserDefaults) {
        let suiteName = "test.recents.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        let manager = RecentFilesManager(defaults: defaults, bookmarkManager: .shared)
        return (manager, defaults)
    }

    @Test func addRecentFile_addsToList() {
        let (sut, _) = makeSUT()
        let url = URL(fileURLWithPath: "/tmp/test-recent.md")

        sut.addRecentFile(url)

        #expect(sut.count == 1)
    }

    @Test func addRecentFile_duplicateMoveToTop() {
        let (sut, _) = makeSUT()
        let url1 = URL(fileURLWithPath: "/tmp/file1.md")
        let url2 = URL(fileURLWithPath: "/tmp/file2.md")

        sut.addRecentFile(url1)
        sut.addRecentFile(url2)
        sut.addRecentFile(url1)

        #expect(sut.count == 2)
    }

    @Test func removeRecentFile_removesFromList() {
        let (sut, _) = makeSUT()
        let url = URL(fileURLWithPath: "/tmp/test-remove.md")

        sut.addRecentFile(url)
        sut.removeRecentFile(url)

        #expect(sut.count == 0)
    }

    @Test func clearRecents_emptiesList() {
        let (sut, _) = makeSUT()
        sut.addRecentFile(URL(fileURLWithPath: "/tmp/a.md"))
        sut.addRecentFile(URL(fileURLWithPath: "/tmp/b.md"))

        sut.clearRecents()

        #expect(sut.count == 0)
    }

    @Test func addRecentFile_limitsToMaxSize() {
        let (sut, _) = makeSUT()
        for i in 0..<15 {
            sut.addRecentFile(URL(fileURLWithPath: "/tmp/file\(i).md"))
        }

        #expect(sut.count == 10)
    }
}

// MARK: - FavoritesManager Tests

struct FavoritesManagerTests {

    private func makeSUT() -> (FavoritesManager, UserDefaults) {
        let suiteName = "test.favorites.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        let manager = FavoritesManager(defaults: defaults, bookmarkManager: .shared)
        return (manager, defaults)
    }

    @Test func addFavorite_addsToList() {
        let (sut, _) = makeSUT()
        let url = URL(fileURLWithPath: "/tmp/fav.md")

        sut.addFavorite(url)

        #expect(sut.isFavorite(url) == true)
        #expect(sut.count == 1)
    }

    @Test func removeFavorite_removesFromList() {
        let (sut, _) = makeSUT()
        let url = URL(fileURLWithPath: "/tmp/fav-remove.md")

        sut.addFavorite(url)
        sut.removeFavorite(url)

        #expect(sut.isFavorite(url) == false)
        #expect(sut.count == 0)
    }

    @Test func toggleFavorite_addsWhenNotFavorite() {
        let (sut, _) = makeSUT()
        let url = URL(fileURLWithPath: "/tmp/toggle.md")

        sut.toggleFavorite(url)

        #expect(sut.isFavorite(url) == true)
    }

    @Test func toggleFavorite_removesWhenFavorite() {
        let (sut, _) = makeSUT()
        let url = URL(fileURLWithPath: "/tmp/toggle2.md")

        sut.addFavorite(url)
        sut.toggleFavorite(url)

        #expect(sut.isFavorite(url) == false)
    }

    @Test func addFavorite_noDuplicates() {
        let (sut, _) = makeSUT()
        let url = URL(fileURLWithPath: "/tmp/dup.md")

        sut.addFavorite(url)
        sut.addFavorite(url)

        #expect(sut.count == 1)
    }

    @Test func clearFavorites_emptiesList() {
        let (sut, _) = makeSUT()
        sut.addFavorite(URL(fileURLWithPath: "/tmp/c.md"))
        sut.addFavorite(URL(fileURLWithPath: "/tmp/d.md"))

        sut.clearFavorites()

        #expect(sut.count == 0)
    }
}

// MARK: - DocumentViewModel Tests

@MainActor
struct DocumentViewModelTests {

    private func makeSUT() -> DocumentViewModel {
        let suiteName = "test.vm.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        let recents = RecentFilesManager(defaults: defaults, bookmarkManager: .shared)
        let favorites = FavoritesManager(defaults: defaults, bookmarkManager: .shared)
        return DocumentViewModel(recentFilesManager: recents, favoritesManager: favorites)
    }

    @Test func initialState_noDocument() {
        let sut = makeSUT()

        #expect(sut.hasOpenDocument == false)
        #expect(sut.activeTab == nil)
        #expect(sut.tabs.isEmpty)
        #expect(sut.currentFileName == "SimpleMD")
    }

    @Test func loadDocument_success() async {
        let sut = makeSUT()
        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("test-\(UUID().uuidString).md")
        try? "# Hello World".write(to: tempFile, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tempFile) }

        await sut.loadDocument(from: tempFile)

        #expect(sut.hasOpenDocument == true)
        #expect(sut.tabs.count == 1)
        #expect(sut.editableContent == "# Hello World")
    }

    @Test func loadDocument_failure() async {
        let sut = makeSUT()
        let badURL = URL(fileURLWithPath: "/nonexistent/path/file.md")

        await sut.loadDocument(from: badURL)

        #expect(sut.hasOpenDocument == false)
        #expect(sut.tabs.isEmpty)
        #expect(sut.errorMessage != nil)
        #expect(sut.isShowingError == true)
    }

    @Test func closeTab_removesTab() async {
        let sut = makeSUT()
        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("test-close-\(UUID().uuidString).md")
        try? "# Test".write(to: tempFile, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tempFile) }

        await sut.loadDocument(from: tempFile)
        sut.closeCurrentTab()

        #expect(sut.hasOpenDocument == false)
        #expect(sut.tabs.isEmpty)
    }

    @Test func multipleTabs_switchBetween() async {
        let sut = makeSUT()
        let file1 = FileManager.default.temporaryDirectory.appendingPathComponent("tab1-\(UUID().uuidString).md")
        let file2 = FileManager.default.temporaryDirectory.appendingPathComponent("tab2-\(UUID().uuidString).md")
        try? "# File 1".write(to: file1, atomically: true, encoding: .utf8)
        try? "# File 2".write(to: file2, atomically: true, encoding: .utf8)
        defer {
            try? FileManager.default.removeItem(at: file1)
            try? FileManager.default.removeItem(at: file2)
        }

        await sut.loadDocument(from: file1)
        await sut.loadDocument(from: file2)

        #expect(sut.tabs.count == 2)
        #expect(sut.editableContent == "# File 2")

        sut.selectTab(sut.tabs[0].id)
        #expect(sut.editableContent == "# File 1")
    }

    @Test func toggleFavorite_togglesState() async {
        let sut = makeSUT()
        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("test-fav-\(UUID().uuidString).md")
        try? "# Fav Test".write(to: tempFile, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tempFile) }

        await sut.loadDocument(from: tempFile)
        sut.toggleFavorite()

        #expect(sut.isCurrentFileFavorite == true)

        sut.toggleFavorite()
        #expect(sut.isCurrentFileFavorite == false)
    }

    @Test func loadDuplicate_switchesToExisting() async {
        let sut = makeSUT()
        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("test-dup-\(UUID().uuidString).md")
        try? "# Dup".write(to: tempFile, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tempFile) }

        await sut.loadDocument(from: tempFile)
        await sut.loadDocument(from: tempFile)

        #expect(sut.tabs.count == 1)
    }
}

// MARK: - Localization Tests

struct LocalizationTests {

    private func localizedBundle(_ language: String) -> Bundle? {
        let main = Bundle(for: DocumentViewModel.self)
        guard let path = main.path(forResource: language, ofType: "lproj") else { return nil }
        return Bundle(path: path)
    }

    @Test func allSupportedLanguagesAreCompiledIntoTheBundle() {
        for language in ["pt-BR", "en", "es", "fr", "it", "de", "ja", "zh-Hans", "ko"] {
            #expect(localizedBundle(language) != nil, "Missing \(language).lproj")
        }
    }

    @Test func sidebarGroupsTitleIsTranslated() {
        let expected = [
            "pt-BR": "Grupos", "en": "Groups", "es": "Grupos", "fr": "Groupes", "it": "Gruppi", "de": "Gruppen",
            "ja": "グループ", "zh-Hans": "分组", "ko": "그룹",
        ]
        for (language, title) in expected {
            let value = localizedBundle(language)?.localizedString(forKey: "Grupos", value: "MISSING", table: nil)
            #expect(value == title, "\(language): \(value ?? "nil")")
        }
    }

    @Test func errorMessagesAreTranslated() {
        let value = localizedBundle("es")?.localizedString(forKey: "Não foi possível salvar: %@", value: "MISSING", table: nil)
        #expect(value == "No se pudo guardar: %@")
    }

    @Test func helpContentIsTranslatedInEveryLanguage() {
        for language in ["pt-BR", "en", "es", "fr", "it", "de", "ja", "zh-Hans", "ko"] {
            let bundle = localizedBundle(language)
            for topic in HelpTopic.allCases {
                for key in [topic.title] + topic.items {
                    let value = bundle?.localizedString(forKey: key, value: "MISSING", table: nil)
                    #expect(value != nil && value != "MISSING", "\(language) is missing: \(key)")
                }
            }
        }
    }

    @Test func helpHasContentForEveryTopicExceptShortcuts() {
        for topic in HelpTopic.allCases where topic != .shortcuts {
            #expect(!topic.items.isEmpty, "\(topic) has no items")
        }
    }
}

// MARK: - Outline / TOC Anchor Tests

struct OutlineItemTests {

    @Test func anchorKeepsAccentedLetters() {
        let items = OutlineItem.parse(from: "# Índice\n## Configuração Inicial")
        #expect(items.map(\.anchor) == ["índice", "configuração-inicial"])
    }

    @Test func anchorStripsInlineMarkdownAndPunctuation() {
        let items = OutlineItem.parse(from: "## **Bold** and `code`, ok?")
        #expect(items.first?.anchor == "bold-and-code-ok")
    }

    @Test func duplicateHeadingsGetUniqueAnchors() {
        let items = OutlineItem.parse(from: "# Uso\n## Uso\n## Uso")
        #expect(items.map(\.anchor) == ["uso", "uso-1", "uso-2"])
    }

    @MainActor
    @Test func generatedTOCLinksPointToHeadingAnchors() async {
        let suite = "test.toc.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let sut = DocumentViewModel(
            recentFilesManager: RecentFilesManager(defaults: defaults, bookmarkManager: .shared),
            favoritesManager: FavoritesManager(defaults: defaults, bookmarkManager: .shared)
        )
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("toc-\(UUID().uuidString).md")
        try? "# Título Principal\n## Seção 1".write(to: file, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: file) }

        await sut.loadDocument(from: file)
        sut.generateTOC()

        #expect(sut.editableContent.contains("(#título-principal)"))
        #expect(sut.editableContent.contains("(#seção-1)"))
    }
}

// MARK: - PDF Export Tests

@MainActor
struct PDFExporterTests {

    @Test func pageRangesCoverTheWholeDocumentWithoutGaps() {
        let height: CGFloat = 4000
        let ranges = PDFExportJob.pageRanges(totalHeight: height, breaks: [500, 1100, 1700, 2300, 2900, 3500])
        #expect(ranges.count > 1)
        #expect(ranges.first?.lowerBound == 0)
        #expect(ranges.last?.upperBound == height)
        for (previous, next) in zip(ranges, ranges.dropFirst()) {
            #expect(previous.upperBound == next.lowerBound)
        }
    }

    @Test func pageRangesPreferBreakingBetweenBlocks() {
        let ranges = PDFExportJob.pageRanges(totalHeight: 3000, breaks: [900, 1100, 2000])
        #expect(ranges.first?.upperBound == 1100)
    }

    @Test func longDocumentIsExportedAsMultiplePages() async throws {
        let sections = (1...80).map { index in
            "## Section \(index)\n\n" + String(repeating: "Lorem ipsum dolor sit amet. ", count: 25)
        }
        let html = MarkdownRenderer.render(markdown: sections.joined(separator: "\n\n"))

        let document = try await PDFExportJob(html: html).render()

        #expect(document.pageCount > 1)
        #expect(document.string?.contains("Section 80") == true)
    }
}
