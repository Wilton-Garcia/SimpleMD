import SwiftUI
import UniformTypeIdentifiers

struct GroupsSectionView: View {
    @ObservedObject var groupsManager: GroupsManager
    let onFileSelect: (URL) -> Void

    @State private var isCreatingGroup = false
    @State private var newGroupName = ""
    @State private var creatingSubgroupOf: UUID?

    var body: some View {
        DisclosureGroup("Grupos") {
            ForEach(groupsManager.rootGroups) { group in
                GroupRowView(
                    group: group,
                    groupsManager: groupsManager,
                    onFileSelect: onFileSelect,
                    onCreateSubgroup: { parentId in
                        creatingSubgroupOf = parentId
                        isCreatingGroup = true
                        newGroupName = ""
                    }
                )
            }

            // Create group button
            Button(action: {
                creatingSubgroupOf = nil
                isCreatingGroup = true
                newGroupName = ""
            }) {
                Label("Novo Grupo", systemImage: "folder.badge.plus")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .foregroundColor(.accentColor)
            .padding(.top, 4)

            // Inline text field for creating group
            if isCreatingGroup {
                HStack {
                    TextField("Nome do grupo", text: $newGroupName)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                        .onSubmit {
                            if !newGroupName.isEmpty {
                                groupsManager.createGroup(name: newGroupName, parentId: creatingSubgroupOf)
                                isCreatingGroup = false
                                newGroupName = ""
                            }
                        }
                    Button("OK") {
                        if !newGroupName.isEmpty {
                            groupsManager.createGroup(name: newGroupName, parentId: creatingSubgroupOf)
                        }
                        isCreatingGroup = false
                        newGroupName = ""
                    }
                    .font(.caption)
                    Button("✕") {
                        isCreatingGroup = false
                    }
                    .font(.caption)
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct GroupRowView: View {
    let group: FileGroup
    @ObservedObject var groupsManager: GroupsManager
    let onFileSelect: (URL) -> Void
    let onCreateSubgroup: (UUID) -> Void

    @State private var isRenaming = false
    @State private var renameText = ""
    @State private var isDropTargeted = false

    var body: some View {
        DisclosureGroup {
            // Subgroups
            ForEach(groupsManager.subgroups(of: group.id)) { subgroup in
                GroupRowView(
                    group: subgroup,
                    groupsManager: groupsManager,
                    onFileSelect: onFileSelect,
                    onCreateSubgroup: onCreateSubgroup
                )
                .padding(.leading, 8)
            }

            // Files in this group
            ForEach(group.urls, id: \.self) { url in
                Button(action: { onFileSelect(url) }) {
                    Label {
                        Text(url.deletingPathExtension().lastPathComponent)
                            .font(.system(size: 12))
                            .lineLimit(1)
                    } icon: {
                        Image(systemName: "doc.text")
                            .foregroundColor(.secondary)
                            .font(.system(size: 10))
                    }
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Remover do Grupo") {
                        groupsManager.removeFile(url, from: group.id)
                    }
                }
            }

            // Actions
            HStack(spacing: 12) {
                Button(action: { onCreateSubgroup(group.id) }) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 10))
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
                .help("Criar Subgrupo")
            }
            .padding(.top, 2)
        } label: {
            if isRenaming {
                TextField("Nome", text: $renameText)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12))
                    .onSubmit {
                        if !renameText.isEmpty {
                            groupsManager.renameGroup(group.id, to: renameText)
                        }
                        isRenaming = false
                    }
            } else {
                Label {
                    Text(group.name)
                        .font(.system(size: 13))
                } icon: {
                    Image(systemName: "folder.fill")
                        .foregroundColor(.accentColor)
                        .font(.system(size: 11))
                }
            }
        }
        .contextMenu {
            Button("Adicionar Arquivo Aberto…") {
                NotificationCenter.default.post(name: .addCurrentFileToGroup, object: group.id)
            }

            Button("Novo Arquivo no Grupo…") {
                let panel = NSSavePanel()
                panel.title = String(localized: "Novo Arquivo")
                panel.allowedContentTypes = [.init(filenameExtension: "md")!].compactMap { $0 }
                panel.nameFieldStringValue = "Sem Título.md"
                panel.canCreateDirectories = true
                guard panel.runModal() == .OK, let url = panel.url else { return }
                try? "".write(to: url, atomically: true, encoding: .utf8)
                groupsManager.addFile(url, to: group.id)
                onFileSelect(url)
            }

            Divider()

            Button("Renomear") {
                renameText = group.name
                isRenaming = true
            }
            Button("Criar Subgrupo") {
                onCreateSubgroup(group.id)
            }
            Divider()
            Button("Excluir Grupo", role: .destructive) {
                groupsManager.deleteGroup(group.id)
            }
        }
        .onDrop(of: [.fileURL, .utf8PlainText], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers)
        }
        .background(isDropTargeted ? Color.accentColor.opacity(0.15) : Color.clear)
        .cornerRadius(4)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var handled = false
        for provider in providers {
            // Handle file URL drops
            if provider.hasItemConformingToTypeIdentifier("public.file-url") {
                provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
                    guard let data = item as? Data,
                          let url = URL(dataRepresentation: data, relativeTo: nil),
                          ["md", "markdown", "mdown", "mkd"].contains(url.pathExtension.lowercased()) else { return }
                    DispatchQueue.main.async {
                        groupsManager.addFile(url, to: group.id)
                    }
                }
                handled = true
            }
            // Handle plain text drops (tab path from drag)
            if provider.hasItemConformingToTypeIdentifier("public.utf8-plain-text") {
                provider.loadItem(forTypeIdentifier: "public.utf8-plain-text", options: nil) { item, _ in
                    guard let data = item as? Data,
                          let path = String(data: data, encoding: .utf8) else { return }
                    let url = URL(fileURLWithPath: path)
                    guard ["md", "markdown", "mdown", "mkd"].contains(url.pathExtension.lowercased()) else { return }
                    DispatchQueue.main.async {
                        groupsManager.addFile(url, to: group.id)
                    }
                }
                handled = true
            }
        }
        return handled
    }
}
