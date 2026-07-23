//
//  SimpleMDTests.swift
//  SimpleMDTests
//
//  Created by T46649 on 22/07/26.
//

import Testing
import Foundation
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
