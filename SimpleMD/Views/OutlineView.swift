import SwiftUI

struct OutlineView: View {
    let items: [OutlineItem]
    let onSelect: (OutlineItem) -> Void

    var body: some View {
        if items.isEmpty {
            Text("Nenhum heading encontrado")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding()
        } else {
            ForEach(items) { item in
                Button(action: { onSelect(item) }) {
                    HStack(spacing: 6) {
                        Text(headingTag(item.level))
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(headingColor(item.level))
                            .cornerRadius(3)

                        Text(item.title)
                            .font(.system(size: 12))
                            .lineLimit(1)
                            .foregroundColor(.primary)
                    }
                    .padding(.leading, CGFloat(item.level - 1) * 12)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func headingTag(_ level: Int) -> String {
        "H\(level)"
    }

    private func headingColor(_ level: Int) -> Color {
        switch level {
        case 1: return .blue
        case 2: return .purple
        case 3: return .orange
        case 4: return .green
        case 5: return .pink
        default: return .gray
        }
    }
}
