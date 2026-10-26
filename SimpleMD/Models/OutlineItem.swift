import Foundation

struct OutlineItem: Identifiable {
    let id = UUID()
    let level: Int
    let title: String
    let lineIndex: Int
    /// Heading id in the rendered preview (matches `slugify` in MarkdownRenderer's JS).
    let anchor: String

    /// Slug rules shared with the preview: strip inline markdown, lowercase,
    /// whitespace to "-", keep only letters, marks, numbers, "_" and "-".
    static func slug(for title: String) -> String {
        var text = title.replacingOccurrences(
            of: #"\[([^\]]*)\]\([^)]*\)"#, with: "$1", options: .regularExpression)
        text = text.replacingOccurrences(of: #"[*`~]"#, with: "", options: .regularExpression)
        text = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        text = text.replacingOccurrences(of: #"\s+"#, with: "-", options: .regularExpression)
        return text.replacingOccurrences(
            of: #"[^\p{L}\p{M}\p{N}_\-]"#, with: "", options: .regularExpression)
    }

    /// Parses all headings from a markdown string.
    static func parse(from markdown: String) -> [OutlineItem] {
        let lines = markdown.components(separatedBy: "\n")
        var items: [OutlineItem] = []
        var inCodeBlock = false
        var usedAnchors: [String: Int] = [:]

        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                inCodeBlock.toggle()
                continue
            }
            guard !inCodeBlock else { continue }

            let hashCount = trimmed.prefix(while: { $0 == "#" }).count
            if hashCount >= 1 && hashCount <= 6 && trimmed.count > hashCount + 1
                && trimmed[trimmed.index(trimmed.startIndex, offsetBy: hashCount)] == " " {
                let title = String(trimmed.dropFirst(hashCount + 1))
                let base = slug(for: title)
                let count = usedAnchors[base, default: 0]
                usedAnchors[base] = count + 1
                let anchor = count == 0 ? base : "\(base)-\(count)"
                items.append(OutlineItem(level: hashCount, title: title, lineIndex: index, anchor: anchor))
            }
        }
        return items
    }
}
