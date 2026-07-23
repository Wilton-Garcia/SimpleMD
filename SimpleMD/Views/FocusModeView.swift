import SwiftUI

/// Full-screen distraction-free writing/reading mode.
struct FocusModeView: View {
    let content: String
    let zoom: CGFloat
    let baseURL: URL?
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            Color(nsColor: .textBackgroundColor)
                .ignoresSafeArea()

            MarkdownWebView(
                html: MarkdownRenderer.render(markdown: content, zoom: zoom * 1.1),
                baseURL: baseURL
            )
            .frame(maxWidth: 750)
            .padding(.vertical, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topTrailing) {
            Button(action: { isPresented = false }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .padding(20)
        }
        .onExitCommand { isPresented = false }
    }
}
