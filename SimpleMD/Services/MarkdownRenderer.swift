import Foundation

/// Converts Markdown text to a styled HTML document using marked.js for full spec compliance.
final class MarkdownRenderer {

    static func render(markdown: String, zoom: CGFloat = 1.0, baseURL: URL? = nil) -> String {
        // Pre-process: embed local images as base64 data URIs
        let processed = baseURL != nil ? embedLocalImages(in: markdown, baseURL: baseURL!) : markdown
        let escapedMarkdown = escapeForJS(processed)
        return buildHTML(markdownJS: escapedMarkdown, zoom: zoom)
    }

    /// Scans markdown for local image references and converts them to base64 data URIs.
    private static func embedLocalImages(in markdown: String, baseURL: URL) -> String {
        // Start accessing the directory to read images (sandbox)
        let accessing = baseURL.startAccessingSecurityScopedResource()
        defer { if accessing { baseURL.stopAccessingSecurityScopedResource() } }

        var result = markdown

        // Pattern 1: Markdown images ![alt](path)
        if let regex = try? NSRegularExpression(pattern: #"!\[([^\]]*)\]\(([^)]+)\)"#) {
            let matches = regex.matches(in: result, range: NSRange(result.startIndex..., in: result))
            for match in matches.reversed() {
                guard let pathRange = Range(match.range(at: 2), in: result) else { continue }
                let path = String(result[pathRange])
                if let dataURI = fileToDataURI(path: path, baseURL: baseURL) {
                    result = result.replacingCharacters(in: pathRange, with: dataURI)
                }
            }
        }

        // Pattern 2: HTML <img src="path">
        if let regex = try? NSRegularExpression(pattern: #"<img\s+[^>]*src="([^"]+)"#) {
            let matches = regex.matches(in: result, range: NSRange(result.startIndex..., in: result))
            for match in matches.reversed() {
                guard let pathRange = Range(match.range(at: 1), in: result) else { continue }
                let path = String(result[pathRange])
                if let dataURI = fileToDataURI(path: path, baseURL: baseURL) {
                    result = result.replacingCharacters(in: pathRange, with: dataURI)
                }
            }
        }

        return result
    }

    /// Converts a relative file path to a base64 data URI, or returns nil if not a local file.
    private static func fileToDataURI(path: String, baseURL: URL) -> String? {
        // Skip URLs (http, https, data, blob)
        guard !path.hasPrefix("http://"), !path.hasPrefix("https://"),
              !path.hasPrefix("data:"), !path.hasPrefix("blob:") else { return nil }

        let fileURL = baseURL.appendingPathComponent(path)
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL) else { return nil }

        let ext = fileURL.pathExtension.lowercased()
        let mime: String
        switch ext {
        case "png": mime = "image/png"
        case "jpg", "jpeg": mime = "image/jpeg"
        case "gif": mime = "image/gif"
        case "svg": mime = "image/svg+xml"
        case "webp": mime = "image/webp"
        case "bmp": mime = "image/bmp"
        case "ico": mime = "image/x-icon"
        default: mime = "application/octet-stream"
        }

        return "data:\(mime);base64,\(data.base64EncodedString())"
    }

    /// Escapes markdown content for safe embedding in a JavaScript string.
    private static func escapeForJS(_ text: String) -> String {
        // Use JSON encoding which handles all special characters
        guard let data = try? JSONEncoder().encode(text),
              let jsonString = String(data: data, encoding: .utf8) else {
            return "\"\""
        }
        return jsonString
    }

    private static func buildHTML(markdownJS: String, zoom: CGFloat) -> String {
        let fontSizePx = Int(15.0 * zoom)
        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <style>
        :root { color-scheme: light dark; }

        body {
            font-family: -apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif;
            font-size: \(fontSizePx)px;
            line-height: 1.75;
            color: #1d1d1f;
            background: #ffffff;
            max-width: 720px;
            margin: 0 auto;
            padding: 40px 48px 80px;
            -webkit-font-smoothing: antialiased;
            word-wrap: break-word;
        }

        h1 { font-size: 2em; font-weight: 700; margin: 1.4em 0 0.6em; letter-spacing: -0.025em; }
        h2 { font-size: 1.5em; font-weight: 600; margin: 1.3em 0 0.5em; letter-spacing: -0.015em; }
        h3 { font-size: 1.25em; font-weight: 600; margin: 1.1em 0 0.4em; }
        h4 { font-size: 1.1em; font-weight: 600; margin: 1em 0 0.4em; }
        h5, h6 { font-size: 1em; font-weight: 600; margin: 0.9em 0 0.3em; color: #6e6e73; }

        p { margin: 0.8em 0; }

        a { color: #0071e3; text-decoration: none; }
        a:hover { text-decoration: underline; }

        code {
            font-family: "SF Mono", SFMono-Regular, Menlo, Monaco, monospace;
            font-size: 0.87em;
            background: rgba(0,0,0,0.05);
            padding: 2px 6px;
            border-radius: 4px;
        }

        pre {
            background: #f5f5f7;
            border: 1px solid #d2d2d7;
            border-radius: 10px;
            padding: 16px 20px;
            overflow-x: auto;
            margin: 1.2em 0;
        }

        pre code {
            background: none;
            padding: 0;
            font-size: 0.85em;
            line-height: 1.55;
        }

        blockquote {
            border-left: 3px solid #d2d2d7;
            margin: 1em 0;
            padding: 0.4em 1.2em;
            color: #6e6e73;
        }

        blockquote p { margin: 0.3em 0; }

        ul, ol { padding-left: 1.6em; margin: 0.6em 0; }
        li { margin: 0.35em 0; }
        li > p { margin: 0.2em 0; }

        hr {
            border: none;
            border-top: 1px solid #d2d2d7;
            margin: 2em 0;
        }

        img {
            max-width: 100%;
            border-radius: 10px;
            margin: 1em 0;
            display: block;
        }

        table {
            border-collapse: collapse;
            width: 100%;
            margin: 1.2em 0;
            font-size: 0.95em;
        }

        table th, table td {
            border: 1px solid #d2d2d7;
            padding: 8px 14px;
            text-align: left;
        }

        table th {
            background: #f5f5f7;
            font-weight: 600;
        }

        del { color: #86868b; }

        dl { margin: 1em 0; }
        dt { font-weight: 600; margin-top: 0.8em; }
        dd { margin-left: 1.5em; color: #6e6e73; }

        .task-list-item { list-style: none; margin-left: -1.6em; }
        .task-list-item input { margin-right: 0.5em; cursor: pointer; }
        .mermaid { text-align: center; margin: 1.5em 0; }
        .mermaid svg { max-width: 100%; }
        .plantuml { text-align: center; margin: 1.5em 0; }
        .plantuml img { max-width: 100%; }
        .katex-display { margin: 1em 0; overflow-x: auto; }
        .wikilink { color: #8b5cf6; text-decoration: underline; text-decoration-style: dotted; }

        /* Dark Mode */
        @media (prefers-color-scheme: dark) {
            body { color: #f5f5f7; background: #1c1c1e; }
            h5, h6 { color: #a1a1a6; }
            code { background: rgba(255,255,255,0.08); }
            pre { background: #2a2a2c; border-color: #38383a; }
            blockquote { border-color: #48484a; color: #a1a1a6; }
            a { color: #64d2ff; }
            hr { border-color: #38383a; }
            table th { background: #2a2a2c; }
            table td, table th { border-color: #38383a; }
            del { color: #6e6e73; }
            dd { color: #a1a1a6; }
        }

        /* Smooth scrolling */
        html { scroll-behavior: smooth; }

        /* Selection color */
        ::selection { background: rgba(0, 113, 227, 0.25); }
        </style>
        </head>
        <body>
        <div id="content"></div>
        <!-- Markdown parser -->
        <script src="https://cdn.jsdelivr.net/npm/marked/marked.min.js"></script>
        <!-- Mermaid diagrams -->
        <script src="https://cdn.jsdelivr.net/npm/mermaid/dist/mermaid.min.js"></script>
        <!-- KaTeX math rendering -->
        <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/katex.min.css">
        <script src="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/katex.min.js"></script>
        <script src="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/contrib/auto-render.min.js"></script>
        <script>
        (function() {
            const raw = \(markdownJS);
            const contentEl = document.getElementById('content');

            if (typeof marked !== 'undefined') {
                marked.setOptions({
                    gfm: true,
                    breaks: false,
                    pedantic: false
                });

                // Custom renderer for mermaid and plantuml code blocks
                const renderer = new marked.Renderer();
                const origCode = renderer.code;
                renderer.code = function(code, lang) {
                    if (lang === 'mermaid') {
                        return '<div class="mermaid">' + code + '</div>';
                    }
                    if (lang === 'plantuml' || lang === 'puml') {
                        const encoded = plantumlEncode(code);
                        return '<div class="plantuml"><img src="https://www.plantuml.com/plantuml/svg/' + encoded + '" alt="PlantUML diagram"></div>';
                    }
                    if (origCode) return origCode.call(this, code, lang);
                    return '<pre><code class="language-' + (lang||'') + '">' + code + '</code></pre>';
                };
                marked.setOptions({ renderer: renderer });

                contentEl.innerHTML = marked.parse(raw);

                // Initialize Mermaid
                if (typeof mermaid !== 'undefined') {
                    mermaid.initialize({ startOnLoad: false, theme: (window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'default') });
                    mermaid.run({ nodes: document.querySelectorAll('.mermaid') });
                }

                // Render KaTeX math
                if (typeof renderMathInElement !== 'undefined') {
                    renderMathInElement(contentEl, {
                        delimiters: [
                            {left: '$$', right: '$$', display: true},
                            {left: '$', right: '$', display: false},
                            {left: '\\\\(', right: '\\\\)', display: false},
                            {left: '\\\\[', right: '\\\\]', display: true}
                        ],
                        throwOnError: false
                    });
                }

                // Make checklists interactive
                contentEl.querySelectorAll('input[type="checkbox"]').forEach(function(cb) {
                    cb.disabled = false;
                    cb.style.cursor = 'pointer';
                });

                // Convert [[wiki links]] to clickable links
                contentEl.innerHTML = contentEl.innerHTML.replace(
                    /\\[\\[([^\\]]+)\\]\\]/g,
                    '<a href="wikilink://$1" class="wikilink">$1</a>'
                );

                // Give every heading an id (same slug rules as OutlineItem.slug in Swift)
                function slugify(text) {
                    return text.trim().toLowerCase()
                        .replace(/\\s+/g, '-')
                        .replace(/[^\\p{L}\\p{M}\\p{N}_-]/gu, '');
                }
                const usedIds = {};
                contentEl.querySelectorAll('h1,h2,h3,h4,h5,h6').forEach(function(h) {
                    const base = slugify(h.textContent);
                    const count = usedIds[base] || 0;
                    usedIds[base] = count + 1;
                    h.id = count === 0 ? base : base + '-' + count;
                });

                // In-page anchors (#section) scroll instead of navigating away
                document.addEventListener('click', function(e) {
                    const link = e.target.closest ? e.target.closest('a[href^="#"]') : null;
                    if (!link) return;
                    e.preventDefault();
                    const target = document.getElementById(decodeURIComponent(link.getAttribute('href').slice(1)));
                    if (target) target.scrollIntoView({behavior: 'smooth', block: 'start'});
                });

            } else {
                // Fallback
                const escaped = raw.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
                contentEl.innerHTML = '<pre style="white-space:pre-wrap">' + escaped + '</pre>';
            }

            // PlantUML text encoder (deflate not available, use hex encoding)
            function plantumlEncode(text) {
                // Use PlantUML's text encoding format
                return '~h' + Array.from(new TextEncoder().encode(text)).map(b => b.toString(16).padStart(2,'0')).join('');
            }
        })();
        </script>
        </body>
        </html>
        """
    }
}
