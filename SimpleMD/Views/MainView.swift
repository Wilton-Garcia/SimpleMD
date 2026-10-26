import SwiftUI
import UniformTypeIdentifiers

struct MainView: View {
    @StateObject private var viewModel = DocumentViewModel()
    @State private var showSnippets = false
    @State private var showRegexSearch = false

    var body: some View {
        ZStack {
            NavigationSplitView {
                SidebarView(viewModel: viewModel)
                    .navigationSplitViewColumnWidth(min: 200, ideal: 240, max: 320)
            } detail: {
                VStack(spacing: 0) {
                if !viewModel.tabs.isEmpty {
                    TabBarView(viewModel: viewModel)
                }

                if viewModel.hasOpenDocument {
                    documentDetailView
                    StatusBarView(viewModel: viewModel)
                } else {
                    EmptyStateView(onOpenFile: { viewModel.openFile() })
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                if viewModel.hasOpenDocument {
                    Button(action: { viewModel.toggleEditing() }) {
                        Image(systemName: viewModel.isEditing ? "eye" : "pencil")
                    }
                    .help(viewModel.isEditing ? LocalizedStringKey("Modo Leitura") : LocalizedStringKey("Modo Edição"))

                    if viewModel.isEditing && viewModel.hasUnsavedChanges {
                        Button(action: { viewModel.saveFile() }) {
                            Image(systemName: "square.and.arrow.down")
                        }
                        .help("Salvar (⌘S)")
                    }

                    // Scroll sync lock (only in edit mode)
                    if viewModel.isEditing {
                        Button(action: { viewModel.isScrollSynced.toggle() }) {
                            Image(systemName: viewModel.isScrollSynced ? "lock.fill" : "lock.open")
                                .foregroundColor(viewModel.isScrollSynced ? .accentColor : .secondary)
                        }
                        .help(viewModel.isScrollSynced ? LocalizedStringKey("Scroll sincronizado (ativo)") : LocalizedStringKey("Scroll sincronizado (desativado)"))
                    }

                    Divider()

                    Button(action: { viewModel.zoomOut() }) {
                        Image(systemName: "minus.magnifyingglass")
                    }
                    .help("Diminuir (⌘-)")

                    Button(action: { viewModel.zoomIn() }) {
                        Image(systemName: "plus.magnifyingglass")
                    }
                    .help("Aumentar (⌘+)")

                    Divider()

                    Button(action: { viewModel.toggleFavorite() }) {
                        Image(systemName: viewModel.isCurrentFileFavorite ? "star.fill" : "star")
                            .foregroundColor(viewModel.isCurrentFileFavorite ? .yellow : .secondary)
                    }
                    .help(viewModel.isCurrentFileFavorite ? LocalizedStringKey("Remover dos Favoritos") : LocalizedStringKey("Adicionar aos Favoritos"))

                    Button(action: { viewModel.closeCurrentTab() }) {
                        Image(systemName: "xmark.circle")
                    }
                    .help("Fechar Aba (⌘W)")
                }
            }
        }
        .navigationTitle(viewModel.currentFileName + (viewModel.hasUnsavedChanges ? " •" : ""))
        .alert("Erro", isPresented: $viewModel.isShowingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? String(localized: "Erro desconhecido"))
        }
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in handleDrop(providers) }
        .modifier(NotificationHandlers(viewModel: viewModel))
        .sheet(isPresented: $showSnippets) {
            SnippetsView { snippet in
                viewModel.editableContent += snippet
            }
        }
        .sheet(isPresented: $showRegexSearch) {
            RegexSearchView(isPresented: $showRegexSearch) { pattern, replacement, isRegex in
                viewModel.regexReplace(pattern: pattern, replacement: replacement, isRegex: isRegex)
            }
        }
        .sheet(isPresented: $viewModel.isShowingSlides) {
            SlideshowView(
                slides: viewModel.slides,
                zoom: viewModel.zoomLevel,
                isPresented: $viewModel.isShowingSlides
            )
        }
        .onChange(of: viewModel.isShowingMindMap) { showing in
            if showing {
                openMindMapWindow()
                viewModel.isShowingMindMap = false
            }
        }
        .sheet(isPresented: $viewModel.isShowingDiff) {
            DiffView(
                originalContent: viewModel.editableContent,
                originalName: viewModel.currentFileName,
                compareContent: viewModel.diffContent,
                isPresented: $viewModel.isShowingDiff
            )
        }
        .onReceive(NotificationCenter.default.publisher(for: .showSnippets)) { _ in
            showSnippets = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .regexSearchRequest)) { _ in
            showRegexSearch = true
        }
        .modifier(NotificationHandlers3(viewModel: viewModel))
        .onReceive(NotificationCenter.default.publisher(for: .slidesRequest)) { _ in
            viewModel.showSlides()
        }
        .onReceive(NotificationCenter.default.publisher(for: .mindMapRequest)) { _ in
            viewModel.showMindMap()
        }
        .onReceive(NotificationCenter.default.publisher(for: .diffRequest)) { _ in
            viewModel.openDiffViewer()
        }

            // Focus mode overlay
            if viewModel.isFocusMode {
                FocusModeView(
                    content: viewModel.editableContent,
                    zoom: viewModel.zoomLevel,
                    baseURL: viewModel.activeTab?.url.deletingLastPathComponent(),
                    isPresented: $viewModel.isFocusMode
                )
                .transition(.opacity)
            }
        } // ZStack
    }

    // MARK: - Detail View

    @ViewBuilder
    private var documentDetailView: some View {
        if viewModel.isEditing {
            HSplitView {
                MarkdownEditorView(
                    text: Binding(
                        get: { viewModel.editableContent },
                        set: { viewModel.editableContent = $0 }
                    ),
                    fontSize: viewModel.editorFontSize,
                    onCursorChange: { line, col in
                        viewModel.cursorLine = line
                        viewModel.cursorColumn = col
                    },
                    isScrollSynced: viewModel.isScrollSynced
                )
                .frame(minWidth: 300)

                MarkdownWebView(
                    html: MarkdownRenderer.render(
                        markdown: viewModel.editableContent,
                        zoom: viewModel.zoomLevel,
                        baseURL: viewModel.activeTab?.url.deletingLastPathComponent()
                    ),
                    baseURL: viewModel.activeTab?.url.deletingLastPathComponent()
                )
                .frame(minWidth: 300)
            }
        } else {
            MarkdownWebView(
                html: MarkdownRenderer.render(
                    markdown: viewModel.editableContent,
                    zoom: viewModel.zoomLevel,
                    baseURL: viewModel.activeTab?.url.deletingLastPathComponent()
                ),
                baseURL: viewModel.activeTab?.url.deletingLastPathComponent()
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Drag & Drop

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil),
                  ["md", "markdown"].contains(url.pathExtension.lowercased()) else { return }
            Task { @MainActor in await viewModel.loadDocument(from: url) }
        }
        return true
    }

    // MARK: - Mind Map Window

    private func openMindMapWindow() {
        let mindMapView = MindMapView(
            outline: viewModel.outline,
            documentName: viewModel.currentFileName,
            isPresented: .constant(true)
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 650),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = String(localized: "Mapa Mental — \(viewModel.currentFileName)")
        window.contentView = NSHostingView(rootView: mindMapView)
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)

        // Store reference in AppDelegate to prevent premature deallocation
        if let appDelegate = NSApp.delegate as? AppDelegate {
            appDelegate.mindMapWindow = window
        }
    }
}

// MARK: - Notification Handlers (extracted to avoid type-checker limits)

struct NotificationHandlers: ViewModifier {
    @ObservedObject var viewModel: DocumentViewModel
    private let nc = NotificationCenter.default

    func body(content: Content) -> some View {
        content
            .onReceive(nc.publisher(for: .openFileRequest)) { _ in viewModel.openFile() }
            .onReceive(nc.publisher(for: .newFileRequest)) { _ in viewModel.newFile() }
            .onReceive(nc.publisher(for: .saveFileRequest)) { _ in viewModel.saveFile() }
            .onReceive(nc.publisher(for: .saveAsFileRequest)) { _ in viewModel.saveFileAs() }
            .onReceive(nc.publisher(for: .renameFileRequest)) { _ in viewModel.renameFile() }
            .onReceive(nc.publisher(for: .closeTabRequest)) { _ in viewModel.closeCurrentTab() }
            .modifier(NotificationHandlers2(viewModel: viewModel))
    }
}

struct NotificationHandlers2: ViewModifier {
    @ObservedObject var viewModel: DocumentViewModel
    private let nc = NotificationCenter.default

    func body(content: Content) -> some View {
        content
            .onReceive(nc.publisher(for: .exportPDFRequest)) { _ in viewModel.exportPDF() }
            .onReceive(nc.publisher(for: .zoomInRequest)) { _ in viewModel.zoomIn() }
            .onReceive(nc.publisher(for: .zoomOutRequest)) { _ in viewModel.zoomOut() }
            .onReceive(nc.publisher(for: .resetZoomRequest)) { _ in viewModel.resetZoom() }
            .onReceive(nc.publisher(for: .toggleEditRequest)) { _ in viewModel.toggleEditing() }
            .onReceive(nc.publisher(for: .openFileFromFinder)) { n in
                if let url = n.object as? URL { Task { await viewModel.loadDocument(from: url) } }
            }
    }
}

struct NotificationHandlers3: ViewModifier {
    @ObservedObject var viewModel: DocumentViewModel
    private let nc = NotificationCenter.default

    func body(content: Content) -> some View {
        content
            .onReceive(nc.publisher(for: .copyHTMLRequest)) { _ in viewModel.copyAsHTML() }
            .onReceive(nc.publisher(for: .shareRequest)) { _ in viewModel.shareDocument() }
            .onReceive(nc.publisher(for: .openURLRequest)) { _ in viewModel.openFromURL() }
            .onReceive(nc.publisher(for: .focusModeRequest)) { _ in viewModel.toggleFocusMode() }
            .onReceive(nc.publisher(for: .generateTOCRequest)) { _ in viewModel.generateTOC() }
            .onReceive(nc.publisher(for: .slidesRequest)) { _ in viewModel.showSlides() }
            .onReceive(nc.publisher(for: .mindMapRequest)) { _ in viewModel.showMindMap() }
            .onReceive(nc.publisher(for: .diffRequest)) { _ in viewModel.openDiffViewer() }
    }
}
