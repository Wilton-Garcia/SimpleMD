import SwiftUI

/// Shows a file tree for a chosen workspace folder.
struct WorkspaceView: View {
    @State private var rootURL: URL?
    @State private var files: [WorkspaceFile] = []
    let onFileSelect: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Workspace")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(action: selectFolder) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .help("Abrir Pasta")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            if files.isEmpty {
                Text("Nenhuma pasta aberta")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 1) {
                        ForEach(files) { file in
                            WorkspaceFileRow(file: file, onSelect: onFileSelect)
                        }
                    }
                    .padding(.horizontal, 8)
                }
            }
        }
    }

    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        rootURL = url
        loadFiles(from: url, depth: 0)
    }

    private func loadFiles(from url: URL, depth: Int) {
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey]) else { return }

        var result: [WorkspaceFile] = []
        let sorted = items.sorted { $0.lastPathComponent < $1.lastPathComponent }

        for item in sorted {
            let isDir = (try? item.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            if isDir {
                result.append(WorkspaceFile(url: item, isDirectory: true, depth: depth))
                // Recursively add files (limit depth to 4)
                if depth < 4 {
                    let sub = loadSubfiles(from: item, depth: depth + 1)
                    result.append(contentsOf: sub)
                }
            } else if ["md", "markdown", "mdown", "mkd"].contains(item.pathExtension.lowercased()) {
                result.append(WorkspaceFile(url: item, isDirectory: false, depth: depth))
            }
        }
        files = result
    }

    private func loadSubfiles(from url: URL, depth: Int) -> [WorkspaceFile] {
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey]) else { return [] }
        var result: [WorkspaceFile] = []
        let sorted = items.sorted { $0.lastPathComponent < $1.lastPathComponent }

        for item in sorted {
            let isDir = (try? item.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            if isDir {
                result.append(WorkspaceFile(url: item, isDirectory: true, depth: depth))
                if depth < 4 {
                    result.append(contentsOf: loadSubfiles(from: item, depth: depth + 1))
                }
            } else if ["md", "markdown"].contains(item.pathExtension.lowercased()) {
                result.append(WorkspaceFile(url: item, isDirectory: false, depth: depth))
            }
        }
        return result
    }
}

struct WorkspaceFile: Identifiable {
    let id = UUID()
    let url: URL
    let isDirectory: Bool
    let depth: Int

    var name: String { url.lastPathComponent }
}

struct WorkspaceFileRow: View {
    let file: WorkspaceFile
    let onSelect: (URL) -> Void

    var body: some View {
        Button(action: {
            if !file.isDirectory { onSelect(file.url) }
        }) {
            HStack(spacing: 4) {
                Image(systemName: file.isDirectory ? "folder.fill" : "doc.text")
                    .font(.system(size: 10))
                    .foregroundColor(file.isDirectory ? .accentColor : .secondary)
                Text(file.name)
                    .font(.system(size: 12))
                    .lineLimit(1)
                    .foregroundColor(file.isDirectory ? .primary : .primary)
                Spacer()
            }
            .padding(.leading, CGFloat(file.depth) * 14)
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(file.isDirectory)
    }
}
