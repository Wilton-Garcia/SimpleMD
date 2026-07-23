import SwiftUI
import WebKit

/// Side-by-side diff viewer for comparing two markdown files.
struct DiffView: View {
    let originalContent: String
    let originalName: String
    let compareContent: String
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Comparação")
                    .font(.headline)
                Spacer()
                Button("Fechar") { isPresented = false }
                    .keyboardShortcut(.escape)
            }
            .padding()

            DiffWebView(html: generateDiffHTML())
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 800, minHeight: 500)
    }

    private func generateDiffHTML() -> String {
        let originalLines = originalContent.components(separatedBy: "\n")
        let compareLines = compareContent.components(separatedBy: "\n")
        let maxLines = max(originalLines.count, compareLines.count)

        var diffRows = ""
        for i in 0..<maxLines {
            let origLine = i < originalLines.count ? escapeHTML(originalLines[i]) : ""
            let compLine = i < compareLines.count ? escapeHTML(compareLines[i]) : ""
            let lineNum = i + 1

            let origClass: String
            let compClass: String
            if i >= originalLines.count {
                origClass = "empty"
                compClass = "added"
            } else if i >= compareLines.count {
                origClass = "removed"
                compClass = "empty"
            } else if originalLines[i] != compareLines[i] {
                origClass = "modified"
                compClass = "modified"
            } else {
                origClass = ""
                compClass = ""
            }

            diffRows += """
            <tr>
                <td class="line-num">\(lineNum)</td>
                <td class="code \(origClass)">\(origLine)</td>
                <td class="line-num">\(lineNum)</td>
                <td class="code \(compClass)">\(compLine)</td>
            </tr>
            """
        }

        return """
        <!DOCTYPE html><html><head><meta charset="utf-8">
        <style>
        :root { color-scheme: light dark; }
        body { margin:0; font-family: "SF Mono", monospace; font-size: 12px; background: #fff; }
        @media (prefers-color-scheme: dark) { body { background: #1c1c1e; color: #f5f5f7; } }
        table { width: 100%; border-collapse: collapse; }
        .line-num { width: 40px; text-align: right; padding: 2px 8px; color: #999; background: #f8f8f8; border-right: 1px solid #e0e0e0; user-select: none; }
        @media (prefers-color-scheme: dark) { .line-num { background: #2a2a2c; border-color: #38383a; } }
        .code { padding: 2px 12px; white-space: pre-wrap; word-break: break-all; }
        .added { background: rgba(0, 200, 80, 0.15); }
        .removed { background: rgba(255, 60, 60, 0.15); }
        .modified { background: rgba(255, 200, 0, 0.12); }
        .empty { background: rgba(128, 128, 128, 0.05); }
        tr { border-bottom: 1px solid rgba(0,0,0,0.04); }
        @media (prefers-color-scheme: dark) { tr { border-color: rgba(255,255,255,0.04); }
            .added { background: rgba(0, 200, 80, 0.1); }
            .removed { background: rgba(255, 60, 60, 0.1); }
            .modified { background: rgba(255, 200, 0, 0.08); }
        }
        .header { padding: 8px 12px; font-weight: bold; background: #f0f0f0; border-bottom: 2px solid #ddd; }
        @media (prefers-color-scheme: dark) { .header { background: #2a2a2c; border-color: #444; } }
        </style></head><body>
        <table>
        <tr><td colspan="2" class="header">\(escapeHTML(originalName)) (atual)</td><td colspan="2" class="header">Arquivo comparado</td></tr>
        \(diffRows)
        </table>
        </body></html>
        """
    }

    private func escapeHTML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}

struct DiffWebView: NSViewRepresentable {
    let html: String

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.loadHTMLString(html, baseURL: nil)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {}
}
