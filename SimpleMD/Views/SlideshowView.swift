import SwiftUI

/// Fullscreen slide presentation using --- as separators.
struct SlideshowView: View {
    let slides: [String]
    let zoom: CGFloat
    @Binding var isPresented: Bool
    @State private var currentSlide = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if !slides.isEmpty && currentSlide < slides.count {
                // Single slide rendered in a centered card
                MarkdownWebView(
                    html: MarkdownRenderer.render(
                        markdown: slides[currentSlide],
                        zoom: zoom * 1.2
                    )
                )
                .id(currentSlide) // Force new WebView per slide
                .frame(width: 820, height: 580)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: .black.opacity(0.5), radius: 30)
            }

            // Invisible tap areas for navigation
            HStack(spacing: 0) {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { previousSlide() }

                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { nextSlide() }
            }

            // Controls bar
            VStack {
                // Slide counter top-right
                HStack {
                    Spacer()
                    Text("\(currentSlide + 1) / \(slides.count)")
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.white.opacity(0.6))
                        .padding(10)
                }

                Spacer()

                // Bottom controls
                HStack(spacing: 24) {
                    Button(action: previousSlide) {
                        Image(systemName: "chevron.left.circle.fill")
                            .font(.system(size: 32))
                    }
                    .disabled(currentSlide == 0)
                    .opacity(currentSlide == 0 ? 0.3 : 1)

                    Button(action: nextSlide) {
                        Image(systemName: "chevron.right.circle.fill")
                            .font(.system(size: 32))
                    }
                    .disabled(currentSlide >= slides.count - 1)
                    .opacity(currentSlide >= slides.count - 1 ? 0.3 : 1)

                    Spacer().frame(width: 40)

                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                    }
                }
                .buttonStyle(.plain)
                .foregroundColor(.white.opacity(0.8))
                .padding(24)
            }
        }
        .onExitCommand { isPresented = false }
    }

    private func nextSlide() {
        withAnimation(.easeInOut(duration: 0.2)) {
            if currentSlide < slides.count - 1 { currentSlide += 1 }
        }
    }

    private func previousSlide() {
        withAnimation(.easeInOut(duration: 0.2)) {
            if currentSlide > 0 { currentSlide -= 1 }
        }
    }
}
