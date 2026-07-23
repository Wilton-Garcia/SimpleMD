import Foundation

/// Represents a single open tab with its own document state.
struct DocumentTab: Identifiable, Equatable {
    let id: UUID
    let document: MarkdownDocument
    var editableContent: String
    var isEditing: Bool

    var name: String { document.name }
    var url: URL { document.url }

    var hasUnsavedChanges: Bool {
        editableContent != document.content
    }

    init(document: MarkdownDocument) {
        self.id = UUID()
        self.document = document
        self.editableContent = document.content
        self.isEditing = false
    }
}
