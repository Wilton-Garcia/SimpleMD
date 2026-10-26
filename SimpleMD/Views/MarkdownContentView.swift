import SwiftUI
import WebKit

// MARK: - Markdown Reader View

struct MarkdownContentView: View {
    let document: MarkdownDocument

    var body: some View {
        MarkdownWebView(html: MarkdownRenderer.render(markdown: document.content))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - WKWebView Wrapper

struct MarkdownWebView: NSViewRepresentable {
    let html: String
    var baseURL: URL?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        guard context.coordinator.lastHTML != html else { return }
        context.coordinator.lastHTML = html
        context.coordinator.baseURL = baseURL

        // Save scroll position before reload
        webView.evaluateJavaScript("document.documentElement.scrollTop || document.body.scrollTop") { result, _ in
            let scrollY = result as? Double ?? 0

            if let baseURL = baseURL {
                let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("simplemd_preview")
                try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
                let tempFile = tempDir.appendingPathComponent("preview.html")
                try? self.html.write(to: tempFile, atomically: true, encoding: .utf8)
                webView.loadFileURL(tempFile, allowingReadAccessTo: tempDir)
            } else {
                webView.loadHTMLString(self.html, baseURL: nil)
            }

            // Restore scroll position after content loads
            context.coordinator.pendingScrollY = scrollY
        }
    }

    class Coordinator: NSObject, WKNavigationDelegate {
        var lastHTML: String?
        var baseURL: URL?
        var scrollObserver: Any?
        var printObserver: Any?
        var scrollSyncObserver: Any?
        var pendingScrollY: Double = 0
        weak var webViewRef: WKWebView?

        deinit {
            if let obs = scrollObserver { NotificationCenter.default.removeObserver(obs) }
            if let obs = printObserver { NotificationCenter.default.removeObserver(obs) }
            if let obs = scrollSyncObserver { NotificationCenter.default.removeObserver(obs) }
        }

        func setup(webView: WKWebView) {
            webViewRef = webView

            // Sync scroll from editor
            scrollSyncObserver = NotificationCenter.default.addObserver(
                forName: .editorScrollSync, object: nil, queue: .main
            ) { [weak self] notification in
                guard let percent = notification.object as? Double,
                      let wv = self?.webViewRef else { return }
                let js = """
                (function() {
                    var maxScroll = document.documentElement.scrollHeight - window.innerHeight;
                    window.scrollTo(0, maxScroll * \(percent));
                })();
                """
                wv.evaluateJavaScript(js)
            }

            scrollObserver = NotificationCenter.default.addObserver(
                forName: .scrollToAnchor, object: nil, queue: .main
            ) { [weak self] notification in
                guard let anchor = notification.object as? String,
                      let wv = self?.webViewRef else { return }
                // Try by ID first, then search headings by text content
                let js = """
                (function() {
                    var el = document.getElementById('\(anchor)');
                    if (!el) {
                        var headings = document.querySelectorAll('h1,h2,h3,h4,h5,h6');
                        for (var h of headings) {
                            var slug = h.textContent.toLowerCase().replace(/\\s+/g, '-').replace(/[^\\w\\-]/g, '');
                            if (slug === '\(anchor)') { el = h; break; }
                        }
                    }
                    if (el) el.scrollIntoView({behavior:'smooth', block:'start'});
                })();
                """
                wv.evaluateJavaScript(js)
            }

            printObserver = NotificationCenter.default.addObserver(
                forName: .printDocumentRequest, object: nil, queue: .main
            ) { [weak self] _ in
                guard let wv = self?.webViewRef else { return }
                wv.evaluateJavaScript("window.print()")
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Restore scroll position after page reload
            if pendingScrollY > 0 {
                webView.evaluateJavaScript("window.scrollTo(0, \(pendingScrollY))")
                pendingScrollY = 0
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard navigationAction.navigationType == .linkActivated,
                  let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            // Handle wiki links: wikilink://notename
            if url.scheme == "wikilink" {
                let noteName = url.host ?? url.path
                if let base = baseURL {
                    // Try to find file with that name in the same directory
                    let extensions = ["md", "markdown", "mdown"]
                    for ext in extensions {
                        let fileURL = base.appendingPathComponent("\(noteName).\(ext)")
                        if FileManager.default.fileExists(atPath: fileURL.path) {
                            NotificationCenter.default.post(name: .openFileFromFinder, object: fileURL)
                            decisionHandler(.cancel)
                            return
                        }
                    }
                    // Try exact match
                    let exactURL = base.appendingPathComponent(noteName)
                    if FileManager.default.fileExists(atPath: exactURL.path) {
                        NotificationCenter.default.post(name: .openFileFromFinder, object: exactURL)
                        decisionHandler(.cancel)
                        return
                    }
                }
                decisionHandler(.cancel)
                return
            }

            // Handle relative links
            if url.scheme == "file" || url.scheme == nil || url.absoluteString.hasPrefix("about:") {
                // Try to resolve relative to document base URL
                if let base = baseURL {
                    let resolved: URL
                    if let path = navigationAction.request.url?.relativePath, !path.isEmpty {
                        resolved = base.appendingPathComponent(path)
                    } else {
                        resolved = url
                    }

                    // If it's a markdown file, open in SimpleMD
                    if ["md", "markdown", "mdown", "mkd"].contains(resolved.pathExtension.lowercased()) {
                        NotificationCenter.default.post(name: .openFileFromFinder, object: resolved)
                        decisionHandler(.cancel)
                        return
                    }

                    // If it exists on disk, reveal in Finder
                    if FileManager.default.fileExists(atPath: resolved.path) {
                        NSWorkspace.shared.selectFile(resolved.path, inFileViewerRootedAtPath: "")
                        decisionHandler(.cancel)
                        return
                    }
                }
                // Can't resolve — ignore silently
                decisionHandler(.cancel)
                return
            }

            // External URLs (http, https) — open in browser
            if url.scheme == "http" || url.scheme == "https" {
                NSWorkspace.shared.open(url)
            }
            decisionHandler(.cancel)
        }
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.suppressesIncrementalRendering = true
        let webView = FindableWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        context.coordinator.setup(webView: webView)
        return webView
    }

    /// Custom WKWebView subclass with inline find bar.
    class FindableWebView: WKWebView {
        private var findBar: NSView?
        private var findField: NSTextField?
        private var matchLabel: NSTextField?

        override func performKeyEquivalent(with event: NSEvent) -> Bool {
            if event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "f" {
                toggleFindBar()
                return true
            }
            if event.keyCode == 53 && findBar?.isHidden == false { // Escape
                hideFindBar()
                return true
            }
            return super.performKeyEquivalent(with: event)
        }

        private func toggleFindBar() {
            if findBar == nil { createFindBar() }
            findBar?.isHidden.toggle()
            if findBar?.isHidden == false {
                findField?.becomeFirstResponder()
                findField?.selectText(nil)
            } else {
                clearHighlights()
            }
        }

        private func hideFindBar() {
            findBar?.isHidden = true
            clearHighlights()
        }

        private func createFindBar() {
            let bar = NSView(frame: NSRect(x: 0, y: 0, width: bounds.width, height: 36))
            bar.autoresizingMask = [.width]
            bar.wantsLayer = true
            bar.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor

            let field = NSTextField(frame: NSRect(x: 8, y: 6, width: 250, height: 24))
            field.placeholderString = String(localized: "Buscar…")
            field.font = .systemFont(ofSize: 13)
            field.bezelStyle = .roundedBezel
            field.target = self
            field.action = #selector(findNext)
            bar.addSubview(field)

            let nextBtn = NSButton(frame: NSRect(x: 266, y: 6, width: 28, height: 24))
            nextBtn.image = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: String(localized: "Próximo"))
            nextBtn.bezelStyle = .inline
            nextBtn.target = self
            nextBtn.action = #selector(findNext)
            bar.addSubview(nextBtn)

            let prevBtn = NSButton(frame: NSRect(x: 294, y: 6, width: 28, height: 24))
            prevBtn.image = NSImage(systemSymbolName: "chevron.up", accessibilityDescription: String(localized: "Anterior"))
            prevBtn.bezelStyle = .inline
            prevBtn.target = self
            prevBtn.action = #selector(findPrevious)
            bar.addSubview(prevBtn)

            let closeBtn = NSButton(frame: NSRect(x: 330, y: 6, width: 28, height: 24))
            closeBtn.image = NSImage(systemSymbolName: "xmark", accessibilityDescription: String(localized: "Fechar"))
            closeBtn.bezelStyle = .inline
            closeBtn.target = self
            closeBtn.action = #selector(closeFindBar)
            bar.addSubview(closeBtn)

            addSubview(bar)
            bar.frame.origin.y = bounds.height - 36
            bar.autoresizingMask = [.width, .minYMargin]

            findBar = bar
            findField = field
        }

        @objc private func findNext() {
            guard let text = findField?.stringValue, !text.isEmpty else { return }
            let escaped = text.replacingOccurrences(of: "'", with: "\\'")
            evaluateJavaScript("window.find('\(escaped)', false, false, true)")
        }

        @objc private func findPrevious() {
            guard let text = findField?.stringValue, !text.isEmpty else { return }
            let escaped = text.replacingOccurrences(of: "'", with: "\\'")
            evaluateJavaScript("window.find('\(escaped)', false, true, true)")
        }

        @objc private func closeFindBar() {
            hideFindBar()
        }

        private func clearHighlights() {
            evaluateJavaScript("window.getSelection().removeAllRanges()")
        }
    }
}

// MARK: - Empty State (Welcome Screen)

struct EmptyStateView: View {
    let onOpenFile: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.richtext")
                .font(.system(size: 64))
                .foregroundStyle(.tertiary)

            Text("SimpleMD")
                .font(.largeTitle)
                .fontWeight(.light)
                .foregroundStyle(.secondary)

            Text("Abra um arquivo Markdown para começar")
                .font(.body)
                .foregroundStyle(.tertiary)

            Button(action: onOpenFile) {
                Label("Abrir Arquivo", systemImage: "doc.badge.plus")
                    .font(.body)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .textBackgroundColor))
    }
}
