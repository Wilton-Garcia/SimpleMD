import AppKit
import PDFKit
import UniformTypeIdentifiers
import WebKit

/// Exports rendered Markdown as a multi-page PDF.
@MainActor
final class PDFExporter {

    private static var activeJobs: [PDFExportJob] = []

    static func exportPDF(markdown: String, suggestedName: String, baseURL: URL? = nil) {
        let panel = NSSavePanel()
        panel.title = String(localized: "Exportar como PDF")
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = suggestedName + ".pdf"
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let outputURL = panel.url else { return }

        let html = MarkdownRenderer.render(markdown: markdown, zoom: 1.0, baseURL: baseURL)
        let job = PDFExportJob(html: html)
        activeJobs.append(job)

        Task {
            defer { activeJobs.removeAll { $0 === job } }
            do {
                let document = try await job.render()
                guard document.write(to: outputURL) else { throw CocoaError(.fileWriteUnknown) }
            } catch {
                let alert = NSAlert()
                alert.messageText = String(localized: "Não foi possível exportar o PDF: \(error.localizedDescription)")
                alert.runModal()
            }
        }
    }
}

/// Renders HTML in an off-screen web view and slices the full page into PDF pages.
@MainActor
final class PDFExportJob: NSObject, WKNavigationDelegate {

    static let pageWidth: CGFloat = 816
    static let pageHeight: CGFloat = 1155 // A4 proportions at pageWidth

    private struct Layout: Decodable {
        let height: CGFloat
        let breaks: [CGFloat]
    }

    private let html: String
    private let webView: WKWebView
    private var loadContinuation: CheckedContinuation<Void, Error>?

    init(html: String) {
        self.html = html
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: Self.pageWidth, height: Self.pageHeight))
        // Always print on a light background, regardless of the app appearance
        webView.appearance = NSAppearance(named: .aqua)
        super.init()
        webView.navigationDelegate = self
    }

    func render() async throws -> PDFDocument {
        try await load()
        await waitForDynamicContent()
        let layout = try await measureLayout()

        // The web view must be as tall as the document so every page can be captured
        webView.frame = NSRect(x: 0, y: 0, width: Self.pageWidth, height: ceil(layout.height))
        try await Task.sleep(nanoseconds: 300_000_000)

        let document = PDFDocument()
        for range in Self.pageRanges(totalHeight: layout.height, breaks: layout.breaks) {
            let configuration = WKPDFConfiguration()
            configuration.rect = CGRect(x: 0, y: range.lowerBound, width: Self.pageWidth, height: range.upperBound - range.lowerBound)
            let data = try await webView.pdf(configuration: configuration)
            if let page = PDFDocument(data: data)?.page(at: 0) {
                document.insert(page, at: document.pageCount)
            }
        }
        return document
    }

    /// Splits the document into page-sized ranges, preferring to break between blocks.
    static func pageRanges(totalHeight: CGFloat, breaks: [CGFloat]) -> [Range<CGFloat>] {
        var ranges: [Range<CGFloat>] = []
        var start: CGFloat = 0
        while start < totalHeight - 1 {
            let limit = start + pageHeight
            if limit >= totalHeight {
                ranges.append(start..<totalHeight)
                break
            }
            let end = breaks.last { $0 > start + pageHeight * 0.5 && $0 <= limit } ?? limit
            ranges.append(start..<end)
            start = end
        }
        return ranges
    }

    // MARK: - Loading

    private func load() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            loadContinuation = continuation
            webView.loadHTMLString(html, baseURL: nil)
        }
    }

    /// Waits (up to ~10s) for Mermaid diagrams and images to finish rendering.
    private func waitForDynamicContent() async {
        let script = """
        (function() {
            var diagrams = document.querySelectorAll('.mermaid');
            for (var i = 0; i < diagrams.length; i++) {
                if (!diagrams[i].getAttribute('data-processed')) return false;
            }
            return Array.from(document.images).every(function(img) { return img.complete; });
        })()
        """
        for _ in 0..<40 {
            if let ready = try? await webView.evaluateJavaScript(script) as? Bool, ready { break }
            try? await Task.sleep(nanoseconds: 250_000_000)
        }
        try? await Task.sleep(nanoseconds: 300_000_000)
    }

    private func measureLayout() async throws -> Layout {
        let script = """
        JSON.stringify({
            height: document.documentElement.scrollHeight,
            breaks: Array.from(document.querySelectorAll('#content > *')).map(function(el) {
                return Math.round(el.getBoundingClientRect().bottom + window.scrollY);
            })
        })
        """
        guard let json = try await webView.evaluateJavaScript(script) as? String,
              let data = json.data(using: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return try JSONDecoder().decode(Layout.self, from: data)
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loadContinuation?.resume()
        loadContinuation = nil
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        loadContinuation?.resume(throwing: error)
        loadContinuation = nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        loadContinuation?.resume(throwing: error)
        loadContinuation = nil
    }
}
