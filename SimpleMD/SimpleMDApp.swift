import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var aboutWindow: NSWindow?
    private var languageWindow: NSWindow?
    private var helpWindow: NSWindow?
    private let helpNavigator = HelpNavigator()
    var mindMapWindow: NSWindow?

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Apply saved language preference before UI loads
        let savedLang = UserDefaults.standard.string(forKey: "appLanguage") ?? "system"
        if savedLang != "system" {
            UserDefaults.standard.set([savedLang], forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            guard ["md", "markdown", "mdown", "mkd", "mkdn"].contains(url.pathExtension.lowercased()) else { continue }
            NotificationCenter.default.post(name: .openFileFromFinder, object: url)
        }
    }

    @objc static func restartApp() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }

    @objc func showAboutWindow() {
        if let window = aboutWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 620),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = String(localized: "Sobre o SimpleMD")
        window.contentView = NSHostingView(rootView: AboutView())
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        aboutWindow = window
    }

    @objc func showHelpWindow() {
        helpNavigator.selected = .gettingStarted
        presentHelpWindow()
    }

    @objc func showShortcutsHelp() {
        helpNavigator.selected = .shortcuts
        presentHelpWindow()
    }

    private func presentHelpWindow() {
        if let window = helpWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 860, height: 560),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = String(localized: "Ajuda do SimpleMD")
        window.contentView = NSHostingView(rootView: HelpView(navigator: helpNavigator))
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        helpWindow = window
    }

    @objc func showLanguageSettings() {
        if let window = languageWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 460),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = String(localized: "Idioma")
        window.contentView = NSHostingView(rootView: LanguageSettingsView())
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        languageWindow = window
    }
}

@main
struct SimpleMDApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            MainView()
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 1100, height: 750)
        .commands {
            // MARK: - App Menu (About)
            CommandGroup(replacing: .appInfo) {
                Button("Sobre o SimpleMD") {
                    NSApp.sendAction(#selector(AppDelegate.showAboutWindow), to: nil, from: nil)
                }

                Divider()

                Button("Idioma…") {
                    NSApp.sendAction(#selector(AppDelegate.showLanguageSettings), to: nil, from: nil)
                }
            }
            // MARK: - File Menu
            // MARK: - Help Menu
            CommandGroup(replacing: .help) {
                Button("Ajuda do SimpleMD") {
                    NSApp.sendAction(#selector(AppDelegate.showHelpWindow), to: nil, from: nil)
                }
                .keyboardShortcut("?", modifiers: .command)

                Button("Atalhos de teclado") {
                    NSApp.sendAction(#selector(AppDelegate.showShortcutsHelp), to: nil, from: nil)
                }
            }

            CommandGroup(replacing: .newItem) {
                Button("Novo Arquivo…") {
                    NotificationCenter.default.post(name: .newFileRequest, object: nil)
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("Abrir Arquivo…") {
                    NotificationCenter.default.post(name: .openFileRequest, object: nil)
                }
                .keyboardShortcut("o", modifiers: .command)
            }

            CommandGroup(replacing: .saveItem) {
                Button("Salvar") {
                    NotificationCenter.default.post(name: .saveFileRequest, object: nil)
                }
                .keyboardShortcut("s", modifiers: .command)

                Button("Salvar Como…") {
                    NotificationCenter.default.post(name: .saveAsFileRequest, object: nil)
                }
                .keyboardShortcut("s", modifiers: [.command, .shift])

                Divider()

                Button("Renomear…") {
                    NotificationCenter.default.post(name: .renameFileRequest, object: nil)
                }

                Divider()

                Button("Exportar como PDF…") {
                    NotificationCenter.default.post(name: .exportPDFRequest, object: nil)
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            }

            CommandGroup(after: .newItem) {
                Button("Fechar Aba") {
                    NotificationCenter.default.post(name: .closeTabRequest, object: nil)
                }
                .keyboardShortcut("w", modifiers: .command)
            }

            // MARK: - Edit Menu (Formatting)
            CommandGroup(after: .pasteboard) {
                Divider()

                Menu("Formatação") {
                    Button("Negrito") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "bold")
                    }
                    .keyboardShortcut("b", modifiers: .command)

                    Button("Itálico") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "italic")
                    }
                    .keyboardShortcut("i", modifiers: .command)

                    Button("Código Inline") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "code")
                    }
                    .keyboardShortcut("k", modifiers: .command)

                    Button("Tachado") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "strikethrough")
                    }
                    .keyboardShortcut("d", modifiers: [.command, .shift])

                    Divider()

                    Button("Heading 1") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "heading1")
                    }
                    .keyboardShortcut("1", modifiers: [.command, .shift])

                    Button("Heading 2") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "heading2")
                    }
                    .keyboardShortcut("2", modifiers: [.command, .shift])

                    Button("Heading 3") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "heading3")
                    }
                    .keyboardShortcut("3", modifiers: [.command, .shift])

                    Divider()

                    Button("Link") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "link")
                    }
                    .keyboardShortcut("k", modifiers: [.command, .shift])

                    Button("Imagem") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "image")
                    }

                    Button("Bloco de Código") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "codeBlock")
                    }

                    Button("Citação") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "quote")
                    }

                    Button("Lista") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "list")
                    }

                    Button("Lista Numerada") {
                        NotificationCenter.default.post(name: .insertFormatting, object: "orderedList")
                    }
                }
            }

            // MARK: - View Menu (Zoom + Edit Toggle + Focus)
            CommandGroup(after: .toolbar) {
                Button("Modo Edição/Leitura") {
                    NotificationCenter.default.post(name: .toggleEditRequest, object: nil)
                }
                .keyboardShortcut("e", modifiers: .command)

                Button("Modo Foco") {
                    NotificationCenter.default.post(name: .focusModeRequest, object: nil)
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])

                Divider()

                Button("Aumentar Zoom") {
                    NotificationCenter.default.post(name: .zoomInRequest, object: nil)
                }
                .keyboardShortcut("+", modifiers: .command)

                Button("Diminuir Zoom") {
                    NotificationCenter.default.post(name: .zoomOutRequest, object: nil)
                }
                .keyboardShortcut("-", modifiers: .command)

                Button("Zoom Padrão") {
                    NotificationCenter.default.post(name: .resetZoomRequest, object: nil)
                }
                .keyboardShortcut("0", modifiers: .command)

                Divider()

                Button("Copiar como HTML") {
                    NotificationCenter.default.post(name: .copyHTMLRequest, object: nil)
                }
                .keyboardShortcut("c", modifiers: [.command, .option])

                Button("Inserir Template…") {
                    NotificationCenter.default.post(name: .showSnippets, object: nil)
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])

                Button("Abrir URL…") {
                    NotificationCenter.default.post(name: .openURLRequest, object: nil)
                }
                .keyboardShortcut("u", modifiers: [.command, .shift])

                Button("Compartilhar…") {
                    NotificationCenter.default.post(name: .shareRequest, object: nil)
                }

                Divider()

                Button("Gerar Índice (TOC)") {
                    NotificationCenter.default.post(name: .generateTOCRequest, object: nil)
                }

                Button("Busca Regex…") {
                    NotificationCenter.default.post(name: .regexSearchRequest, object: nil)
                }
                .keyboardShortcut("h", modifiers: [.command, .option])

                Button("Comparar com Arquivo…") {
                    NotificationCenter.default.post(name: .diffRequest, object: nil)
                }

                Divider()

                Button("Apresentação (Slides)") {
                    NotificationCenter.default.post(name: .slidesRequest, object: nil)
                }

                Button("Mapa Mental") {
                    NotificationCenter.default.post(name: .mindMapRequest, object: nil)
                }
            }

            // MARK: - Print
            CommandGroup(replacing: .printItem) {
                Button("Imprimir…") {
                    NotificationCenter.default.post(name: .printDocumentRequest, object: nil)
                }
                .keyboardShortcut("p", modifiers: .command)
            }
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let openFileRequest = Notification.Name("com.simplemd.openFileRequest")
    static let newFileRequest = Notification.Name("com.simplemd.newFileRequest")
    static let saveFileRequest = Notification.Name("com.simplemd.saveFileRequest")
    static let saveAsFileRequest = Notification.Name("com.simplemd.saveAsFileRequest")
    static let renameFileRequest = Notification.Name("com.simplemd.renameFileRequest")
    static let closeTabRequest = Notification.Name("com.simplemd.closeTabRequest")
    static let openFileFromFinder = Notification.Name("com.simplemd.openFileFromFinder")
    static let exportPDFRequest = Notification.Name("com.simplemd.exportPDFRequest")
    static let printDocumentRequest = Notification.Name("com.simplemd.printDocumentRequest")
    static let zoomInRequest = Notification.Name("com.simplemd.zoomInRequest")
    static let zoomOutRequest = Notification.Name("com.simplemd.zoomOutRequest")
    static let resetZoomRequest = Notification.Name("com.simplemd.resetZoomRequest")
    static let toggleEditRequest = Notification.Name("com.simplemd.toggleEditRequest")
    static let insertFormatting = Notification.Name("com.simplemd.insertFormatting")
    static let scrollToLine = Notification.Name("com.simplemd.scrollToLine")
    static let scrollToAnchor = Notification.Name("com.simplemd.scrollToAnchor")
    static let editorScrollSync = Notification.Name("com.simplemd.editorScrollSync")
    static let copyHTMLRequest = Notification.Name("com.simplemd.copyHTMLRequest")
    static let shareRequest = Notification.Name("com.simplemd.shareRequest")
    static let openURLRequest = Notification.Name("com.simplemd.openURLRequest")
    static let focusModeRequest = Notification.Name("com.simplemd.focusModeRequest")
    static let showSnippets = Notification.Name("com.simplemd.showSnippets")
    static let generateTOCRequest = Notification.Name("com.simplemd.generateTOCRequest")
    static let regexSearchRequest = Notification.Name("com.simplemd.regexSearchRequest")
    static let slidesRequest = Notification.Name("com.simplemd.slidesRequest")
    static let mindMapRequest = Notification.Name("com.simplemd.mindMapRequest")
    static let diffRequest = Notification.Name("com.simplemd.diffRequest")
    static let addCurrentFileToGroup = Notification.Name("com.simplemd.addCurrentFileToGroup")
}
