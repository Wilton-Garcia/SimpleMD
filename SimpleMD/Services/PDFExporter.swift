import Foundation
import WebKit
import UniformTypeIdentifiers

/// Exports rendered Markdown as PDF.
@MainActor
final class PDFExporter {

    static func exportPDF(markdown: String, suggestedName: String) {
        let panel = NSSavePanel()
        panel.title = String(localized: "Exportar como PDF")
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = suggestedName + ".pdf"
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let outputURL = panel.url else { return }

        let html = MarkdownRenderer.render(markdown: markdown)
        let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))

        let delegate = PDFNavigationDelegate(outputURL: outputURL, webView: webView)
        webView.navigationDelegate = delegate

        // Prevent dealloc while loading
        objc_setAssociatedObject(webView, "pdfDelegate", delegate, .OBJC_ASSOCIATION_RETAIN)

        webView.loadHTMLString(html, baseURL: nil)
    }
}

private class PDFNavigationDelegate: NSObject, WKNavigationDelegate {
    let outputURL: URL
    let webView: WKWebView

    init(outputURL: URL, webView: WKWebView) {
        self.outputURL = outputURL
        self.webView = webView
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Small delay to let JS (marked.js) execute
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [self] in
            let config = WKPDFConfiguration()
            config.rect = NSRect(x: 0, y: 0, width: 595, height: 842) // A4

            webView.createPDF(configuration: config) { [self] result in
                switch result {
                case .success(let data):
                    try? data.write(to: outputURL)
                case .failure(let error):
                    print("PDF export failed: \(error)")
                }
                // Clean up
                objc_setAssociatedObject(webView, "pdfDelegate", nil, .OBJC_ASSOCIATION_RETAIN)
            }
        }
    }
}
