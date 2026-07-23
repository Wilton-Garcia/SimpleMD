import Foundation

struct OutlineItem: Identifiable {
    let id = UUID()
    let level: Int
    let title: String
    let lineIndex: Int

    /// Parses all headings from a markdown string.
    static func parse(from markdown: String) -> [OutlineItem] {
        let lines = markdown.components(separatedBy: "\n")
        var items: [OutlineItem] = []
        var inCodeBlock = false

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
                items.append(OutlineItem(level: hashCount, title: title, lineIndex: index))
            }
        }
        return items
    }
}
