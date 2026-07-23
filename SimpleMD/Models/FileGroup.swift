import Foundation
import Combine

/// A group/folder to organize markdown files.
struct FileGroup: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var parentId: UUID?
    var fileURLs: [String] // Store paths
    var createdAt: Date

    init(name: String, parentId: UUID? = nil) {
        self.id = UUID()
        self.name = name
        self.parentId = parentId
        self.fileURLs = []
        self.createdAt = Date()
    }

    var urls: [URL] {
        fileURLs.map { URL(fileURLWithPath: $0) }
    }
}

/// Manages file groups with persistence.
final class GroupsManager: ObservableObject {

    static let shared = GroupsManager()

    private static let storageKey = "com.simplemd.fileGroups"
    private let defaults: UserDefaults

    @Published var groups: [FileGroup] = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadGroups()
    }

    // MARK: - Query

    /// Root-level groups (no parent).
    var rootGroups: [FileGroup] {
        groups.filter { $0.parentId == nil }
    }

    /// Subgroups of a given parent.
    func subgroups(of parentId: UUID) -> [FileGroup] {
        groups.filter { $0.parentId == parentId }
    }

    // MARK: - CRUD

    func createGroup(name: String, parentId: UUID? = nil) {
        let group = FileGroup(name: name, parentId: parentId)
        groups.append(group)
        saveGroups()
    }

    func renameGroup(_ id: UUID, to newName: String) {
        guard let index = groups.firstIndex(where: { $0.id == id }) else { return }
        groups[index].name = newName
        saveGroups()
    }

    func deleteGroup(_ id: UUID) {
        // Also delete subgroups recursively
        let children = subgroups(of: id)
        for child in children {
            deleteGroup(child.id)
        }
        groups.removeAll { $0.id == id }
        saveGroups()
    }

    func addFile(_ url: URL, to groupId: UUID) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        let path = url.path
        guard !groups[index].fileURLs.contains(path) else { return }
        groups[index].fileURLs.append(path)
        saveGroups()
    }

    func removeFile(_ url: URL, from groupId: UUID) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        groups[index].fileURLs.removeAll { $0 == url.path }
        saveGroups()
    }

    // MARK: - Persistence

    private func loadGroups() {
        guard let data = defaults.data(forKey: Self.storageKey),
              let decoded = try? JSONDecoder().decode([FileGroup].self, from: data) else {
            groups = []
            return
        }
        groups = decoded
    }

    private func saveGroups() {
        guard let data = try? JSONEncoder().encode(groups) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }
}
