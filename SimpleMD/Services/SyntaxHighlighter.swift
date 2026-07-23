import AppKit

/// Applies markdown syntax highlighting to an NSTextView.
final class SyntaxHighlighter {

    struct Theme {
        let headingColor: NSColor
        let boldFont: NSFont
        let codeColor: NSColor
        let codeBg: NSColor
        let linkColor: NSColor
        let quoteColor: NSColor
        let commentColor: NSColor
        let baseFont: NSFont
        let baseColor: NSColor

        static func `default`(fontSize: CGFloat) -> Theme {
            Theme(
                headingColor: .systemOrange,
                boldFont: .monospacedSystemFont(ofSize: fontSize, weight: .bold),
                codeColor: .systemPink,
                codeBg: NSColor.systemGray.withAlphaComponent(0.12),
                linkColor: .systemBlue,
                quoteColor: .systemGreen,
                commentColor: .systemGray,
                baseFont: .monospacedSystemFont(ofSize: fontSize, weight: .regular),
                baseColor: .textColor
            )
        }
    }

    private static let patterns: [(String, NSRegularExpression.Options)] = {
        let defs: [(String, NSRegularExpression.Options)] = [
            (#"^#{1,6}\s.+$"#, .anchorsMatchLines),       // headings
            (#"\*\*\*.+?\*\*\*"#, []),                     // bold+italic
            (#"\*\*.+?\*\*"#, []),                         // bold
            (#"\*.+?\*"#, []),                              // italic
            (#"`.+?`"#, []),                                // inline code
            (#"^```[\s\S]*?^```"#, .anchorsMatchLines),    // code blocks (multiline)
            (#"\[([^\]]+)\]\([^\)]+\)"#, []),               // links
            (#"^>\s.+$"#, .anchorsMatchLines),              // blockquotes
            (#"^[-*+]\s"#, .anchorsMatchLines),             // list markers
            (#"^\d+\.\s"#, .anchorsMatchLines),             // ordered list markers
        ]
        return defs
    }()

    static func highlight(_ textStorage: NSTextStorage, theme: Theme) {
        let text = textStorage.string
        let fullRange = NSRange(location: 0, length: (text as NSString).length)
        guard fullRange.length > 0 else { return }

        textStorage.beginEditing()

        // Reset base style
        textStorage.addAttributes([
            .font: theme.baseFont,
            .foregroundColor: theme.baseColor,
        ], range: fullRange)
        // Clear any background color
        textStorage.removeAttribute(.backgroundColor, range: fullRange)

        // Headings
        applyRegex(#"^#{1,6}\s.+$"#, options: .anchorsMatchLines, to: textStorage, text: text) { range in
            textStorage.addAttributes([
                .foregroundColor: theme.headingColor,
                .font: theme.boldFont,
            ], range: range)
        }

        // Code blocks (must come before inline patterns)
        applyRegex(#"^```.*$"#, options: .anchorsMatchLines, to: textStorage, text: text) { range in
            textStorage.addAttributes([
                .foregroundColor: theme.commentColor,
                .font: theme.baseFont,
            ], range: range)
        }

        // Bold: **text**
        applyRegex(#"\*\*(.+?)\*\*"#, to: textStorage, text: text) { range in
            textStorage.addAttribute(.font, value: theme.boldFont, range: range)
        }

        // Italic: *text*
        applyRegex(#"(?<!\*)\*(?!\*)(.+?)(?<!\*)\*(?!\*)"#, to: textStorage, text: text) { range in
            let italicFont = NSFontManager.shared.convert(theme.baseFont, toHaveTrait: .italicFontMask)
            textStorage.addAttribute(.font, value: italicFont, range: range)
        }

        // Inline code: `code`
        applyRegex(#"`[^`]+`"#, to: textStorage, text: text) { range in
            textStorage.addAttributes([
                .foregroundColor: theme.codeColor,
                .backgroundColor: theme.codeBg,
            ], range: range)
        }

        // Links: [text](url)
        applyRegex(#"\[([^\]]+)\]\([^\)]+\)"#, to: textStorage, text: text) { range in
            textStorage.addAttribute(.foregroundColor, value: theme.linkColor, range: range)
        }

        // Blockquotes: > text
        applyRegex(#"^>\s.+$"#, options: .anchorsMatchLines, to: textStorage, text: text) { range in
            textStorage.addAttribute(.foregroundColor, value: theme.quoteColor, range: range)
        }

        textStorage.endEditing()
    }

    private static func applyRegex(
        _ pattern: String,
        options: NSRegularExpression.Options = [],
        to storage: NSTextStorage,
        text: String,
        apply: (NSRange) -> Void
    ) {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else { return }
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: (text as NSString).length))
        for match in matches {
            apply(match.range)
        }
    }
}
