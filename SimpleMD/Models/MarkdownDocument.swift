import Foundation

struct MarkdownDocument: Identifiable, Equatable, Hashable {
    let id: UUID
    let url: URL
    let name: String
    let content: String
    let lastOpenedAt: Date

    init(url: URL, content: String, lastOpenedAt: Date = Date()) {
        self.id = UUID()
        self.url = url
        self.name = url.deletingPathExtension().lastPathComponent
        self.content = content
        self.lastOpenedAt = lastOpenedAt
    }
}
