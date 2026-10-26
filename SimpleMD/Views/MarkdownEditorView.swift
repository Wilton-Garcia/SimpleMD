import SwiftUI
import AppKit

/// A code-editor style text view for Markdown editing with syntax highlighting.
struct MarkdownEditorView: NSViewRepresentable {
    @Binding var text: String
    var fontSize: CGFloat = 14
    var onCursorChange: ((Int, Int) -> Void)?
    var isScrollSynced: Bool = true

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else {
            return scrollView
        }

        textView.delegate = context.coordinator
        textView.isEditable = true
        textView.isSelectable = true
        textView.allowsUndo = true
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true
        textView.usesRuler = false

        textView.font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        textView.textColor = NSColor.textColor
        textView.backgroundColor = NSColor.textBackgroundColor
        textView.insertionPointColor = NSColor.controlAccentColor

        textView.textContainerInset = NSSize(width: 20, height: 20)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.widthTracksTextView = true

        textView.string = text
        context.coordinator.applyHighlighting(textView)

        // Listen for formatting commands
        context.coordinator.formattingObserver = NotificationCenter.default.addObserver(
            forName: .insertFormatting, object: nil, queue: .main
        ) { notification in
            guard let type = notification.object as? String else { return }
            context.coordinator.applyFormatting(type, to: textView)
        }

        // Listen for scroll-to-line commands
        context.coordinator.scrollObserver = NotificationCenter.default.addObserver(
            forName: .scrollToLine, object: nil, queue: .main
        ) { notification in
            guard let lineIndex = notification.object as? Int else { return }
            context.coordinator.scrollToLine(lineIndex, in: textView)
        }

        // Observe editor scroll for sync
        let clipView = scrollView.contentView
        clipView.postsBoundsChangedNotifications = true
        let coordinator = context.coordinator
        context.coordinator.scrollSyncObserver = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification, object: clipView, queue: .main
        ) { [weak scrollView, weak coordinator] _ in
            guard let sv = scrollView,
                  let coord = coordinator,
                  coord.isScrollSyncEnabled else { return }
            let contentHeight = sv.documentView?.frame.height ?? 1
            let visibleY = sv.contentView.bounds.origin.y
            let maxScroll = contentHeight - sv.contentView.bounds.height
            let percent = maxScroll > 0 ? visibleY / maxScroll : 0
            NotificationCenter.default.post(name: .editorScrollSync, object: percent)
        }

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }

        // Keep scroll sync state updated in coordinator
        context.coordinator.isScrollSyncEnabled = isScrollSynced

        // Update font size if changed
        let expectedFont = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        if textView.font?.pointSize != fontSize {
            context.coordinator.currentFontSize = fontSize
        }

        if textView.string != text {
            context.coordinator.isUpdating = true
            let selectedRange = textView.selectedRange()
            textView.string = text
            let safeRange = NSRange(
                location: min(selectedRange.location, (text as NSString).length),
                length: 0
            )
            textView.setSelectedRange(safeRange)
            context.coordinator.applyHighlighting(textView)
            context.coordinator.isUpdating = false
        }
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MarkdownEditorView
        var isUpdating = false
        var currentFontSize: CGFloat = 14
        var isScrollSyncEnabled = true
        var formattingObserver: Any?
        var scrollObserver: Any?
        var scrollSyncObserver: Any?

        init(_ parent: MarkdownEditorView) {
            self.parent = parent
            self.currentFontSize = parent.fontSize
        }

        deinit {
            if let obs = formattingObserver { NotificationCenter.default.removeObserver(obs) }
            if let obs = scrollObserver { NotificationCenter.default.removeObserver(obs) }
            if let obs = scrollSyncObserver { NotificationCenter.default.removeObserver(obs) }
        }

        func textDidChange(_ notification: Notification) {
            guard !isUpdating,
                  let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
            applyHighlighting(textView)
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            let text = textView.string as NSString
            let location = textView.selectedRange().location
            guard location <= text.length else { return }

            let lineRange = text.lineRange(for: NSRange(location: location, length: 0))
            let line = text.substring(to: location).components(separatedBy: "\n").count
            let column = location - lineRange.location + 1
            parent.onCursorChange?(line, column)
        }

        func applyHighlighting(_ textView: NSTextView) {
            guard let storage = textView.textStorage else { return }
            let theme = SyntaxHighlighter.Theme.default(fontSize: currentFontSize)
            SyntaxHighlighter.highlight(storage, theme: theme)
        }

        // MARK: - Formatting Insertion

        func applyFormatting(_ type: String, to textView: NSTextView) {
            let selectedRange = textView.selectedRange()
            let text = textView.string as NSString
            let selected = selectedRange.length > 0 ? text.substring(with: selectedRange) : ""

            let (before, after, placeholder): (String, String, String) = {
                switch type {
                case "bold": return ("**", "**", String(localized: "negrito"))
                case "italic": return ("*", "*", String(localized: "itálico"))
                case "code": return ("`", "`", String(localized: "código"))
                case "strikethrough": return ("~~", "~~", String(localized: "texto"))
                case "link": return ("[", "](url)", String(localized: "texto"))
                case "image": return ("![", "](url)", "alt")
                case "heading1": return ("# ", "", String(localized: "Título"))
                case "heading2": return ("## ", "", String(localized: "Título"))
                case "heading3": return ("### ", "", String(localized: "Título"))
                case "quote": return ("> ", "", String(localized: "citação"))
                case "codeBlock": return ("```\n", "\n```", String(localized: "código"))
                case "list": return ("- ", "", String(localized: "item"))
                case "orderedList": return ("1. ", "", String(localized: "item"))
                default: return ("", "", "")
                }
            }()

            let insertion = selected.isEmpty ? "\(before)\(placeholder)\(after)" : "\(before)\(selected)\(after)"

            textView.undoManager?.beginUndoGrouping()
            textView.insertText(insertion, replacementRange: selectedRange)
            textView.undoManager?.endUndoGrouping()

            // Select the placeholder/content for easy replacement
            if selected.isEmpty {
                let selectStart = selectedRange.location + (before as NSString).length
                let selectLength = (placeholder as NSString).length
                textView.setSelectedRange(NSRange(location: selectStart, length: selectLength))
            }
        }

        // MARK: - Scroll to Line

        func scrollToLine(_ lineIndex: Int, in textView: NSTextView) {
            let text = textView.string as NSString
            var currentLine = 0
            var charIndex = 0

            while currentLine < lineIndex && charIndex < text.length {
                if text.character(at: charIndex) == 0x0A { currentLine += 1 }
                charIndex += 1
            }

            let range = NSRange(location: charIndex, length: 0)
            textView.scrollRangeToVisible(range)
            textView.setSelectedRange(range)
            textView.showFindIndicator(for: text.lineRange(for: range))
        }
    }
}
