import SwiftUI

struct SidebarView: View {
    @ObservedObject var viewModel: DocumentViewModel
    @StateObject private var groupsManager = GroupsManager.shared

    var body: some View {
        List {
            // MARK: - Open File Button
            Button(action: { viewModel.openFile() }) {
                Label("Abrir Arquivo", systemImage: "doc.badge.plus")
            }
            .buttonStyle(.plain)
            .padding(.vertical, 4)

            Button(action: { viewModel.newFile() }) {
                Label("Novo Arquivo", systemImage: "plus.square")
            }
            .buttonStyle(.plain)
            .padding(.vertical, 2)

            // MARK: - Search
            TextField("Buscar arquivos…", text: $viewModel.sidebarSearchText)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12))
                .padding(.vertical, 4)

            // MARK: - Outline (when document is open)
            if viewModel.hasOpenDocument && !viewModel.outline.isEmpty {
                DisclosureGroup("Outline") {
                    OutlineView(items: viewModel.outline) { item in
                        // Always scroll in the editor if editing
                        if viewModel.isEditing {
                            NotificationCenter.default.post(name: .scrollToLine, object: item.lineIndex)
                        }
                        // Always scroll in the preview (it's visible in both modes)
                        let anchor = item.title.lowercased()
                            .replacingOccurrences(of: " ", with: "-")
                            .replacingOccurrences(of: #"[^\w\-]"#, with: "", options: .regularExpression)
                        NotificationCenter.default.post(name: .scrollToAnchor, object: anchor)
                    }
                }
            }

            // MARK: - Groups Section
            GroupsSectionView(groupsManager: groupsManager) { url in
                Task { await viewModel.loadDocument(from: url) }
            }

            // MARK: - Favorites Section
            if !viewModel.filteredFavorites.isEmpty {
                DisclosureGroup("Favoritos") {
                    ForEach(viewModel.filteredFavorites, id: \.self) { url in
                        SidebarFileRow(
                            url: url,
                            icon: "star.fill",
                            iconColor: .yellow
                        ) {
                            Task { await viewModel.loadDocument(from: url) }
                        }
                    }
                }
            }

            // MARK: - Recent Files Section
            if !viewModel.filteredRecents.isEmpty {
                DisclosureGroup {
                    ForEach(viewModel.filteredRecents, id: \.self) { url in
                        SidebarFileRow(
                            url: url,
                            icon: "clock",
                            iconColor: .secondary
                        ) {
                            Task { await viewModel.loadDocument(from: url) }
                        }
                    }
                } label: {
                    HStack {
                        Text("Recentes")
                        Spacer()
                        Button("Limpar") {
                            viewModel.clearRecents()
                        }
                        .font(.caption)
                        .buttonStyle(.plain)
                        .foregroundColor(.accentColor)
                    }
                }
            }

            // MARK: - Workspace
            WorkspaceView { url in
                Task { await viewModel.loadDocument(from: url) }
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 200)
        .onReceive(NotificationCenter.default.publisher(for: .addCurrentFileToGroup)) { notification in
            guard let groupId = notification.object as? UUID,
                  let url = viewModel.activeTab?.url else { return }
            groupsManager.addFile(url, to: groupId)
        }
    }
}

// MARK: - Sidebar File Row

struct SidebarFileRow: View {
    let url: URL
    let icon: String
    let iconColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(url.deletingPathExtension().lastPathComponent)
                        .font(.body)
                        .lineLimit(1)
                    Text(url.deletingLastPathComponent().path)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            } icon: {
                Image(systemName: icon)
                    .foregroundColor(iconColor)
            }
        }
        .buttonStyle(.plain)
    }
}
