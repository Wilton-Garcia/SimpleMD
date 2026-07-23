import SwiftUI

/// Visualizes document headings as an interactive mind map using native SwiftUI.
struct MindMapView: View {
    let outline: [OutlineItem]
    let documentName: String
    @Binding var isPresented: Bool
    @State private var zoomLevel: Double = 1.0
    @State private var offset: CGSize = .zero
    @State private var dragOffset: CGSize = .zero

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Text("Mapa Mental — \(documentName)")
                    .font(.headline)

                Spacer()

                Button(action: { zoomLevel = max(0.4, zoomLevel - 0.2) }) {
                    Image(systemName: "minus.magnifyingglass")
                }
                .buttonStyle(.borderless)

                Text("\(Int(zoomLevel * 100))%")
                    .font(.system(size: 11, design: .monospaced))
                    .frame(width: 40)

                Button(action: { zoomLevel = min(3.0, zoomLevel + 0.2) }) {
                    Image(systemName: "plus.magnifyingglass")
                }
                .buttonStyle(.borderless)

                Button(action: { zoomLevel = 1.0; offset = .zero }) {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.borderless)
                .help("Reset")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            // Mind map canvas
            GeometryReader { geo in
                let tree = buildTree()
                let positions = layoutTree(tree: tree, canvasSize: geo.size)

                ZStack {
                    // Lines
                    ForEach(positions.filter { $0.parentIndex != nil }, id: \.id) { node in
                        if let parentIdx = node.parentIndex {
                            let parent = positions[parentIdx]
                            Path { path in
                                path.move(to: CGPoint(x: parent.x + 60, y: parent.y))
                                path.addCurve(
                                    to: CGPoint(x: node.x - 60, y: node.y),
                                    control1: CGPoint(x: (parent.x + node.x) / 2, y: parent.y),
                                    control2: CGPoint(x: (parent.x + node.x) / 2, y: node.y)
                                )
                            }
                            .stroke(Color.secondary.opacity(0.4), lineWidth: 1.5)
                        }
                    }

                    // Nodes
                    ForEach(positions, id: \.id) { node in
                        Text(node.title)
                            .font(.system(size: nodeSize(node.level), weight: node.level <= 1 ? .bold : .regular))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(nodeColor(node.level).opacity(0.15))
                            .cornerRadius(6)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(nodeColor(node.level), lineWidth: 1))
                            .position(x: node.x, y: node.y)
                            .allowsHitTesting(false)
                    }
                }
                .scaleEffect(zoomLevel)
                .offset(x: offset.width + dragOffset.width, y: offset.height + dragOffset.height)
                .background(
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture()
                                .onChanged { value in dragOffset = value.translation }
                                .onEnded { value in
                                    offset.width += value.translation.width
                                    offset.height += value.translation.height
                                    dragOffset = .zero
                                }
                        )
                )
                .onScrollGesture { delta in
                    zoomLevel = max(0.3, min(3.0, zoomLevel + delta * 0.01))
                }
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .frame(minWidth: 600, idealWidth: 900, minHeight: 400, idealHeight: 650)
    }

    // MARK: - Tree Building

    private struct TreeNode {
        let title: String
        let level: Int
        var children: [TreeNode]
    }

    private struct PositionedNode: Identifiable {
        let id = UUID()
        let title: String
        let level: Int
        let x: CGFloat
        let y: CGFloat
        let parentIndex: Int?
    }

    private func buildTree() -> TreeNode {
        var root = TreeNode(title: documentName, level: 0, children: [])

        var nodes: [TreeNode] = []
        for item in outline {
            nodes.append(TreeNode(title: item.title, level: item.level, children: []))
        }

        // Simple: add all as children of root grouped by level
        for node in nodes {
            root.children.append(node)
        }
        return root
    }

    private func layoutTree(tree: TreeNode, canvasSize: CGSize) -> [PositionedNode] {
        var positioned: [PositionedNode] = []
        let startX: CGFloat = 150
        let verticalSpacing: CGFloat = 55
        let horizontalSpacing: CGFloat = 200
        let totalHeight = CGFloat(outline.count) * verticalSpacing
        let centerY = max(canvasSize.height / 2, totalHeight / 2 + 50)

        // Root node
        positioned.append(PositionedNode(title: tree.title, level: 0, x: startX, y: centerY, parentIndex: nil))

        // Layout items vertically with horizontal offset by level
        let startY = centerY - totalHeight / 2

        for (index, item) in outline.enumerated() {
            let x = startX + CGFloat(item.level) * horizontalSpacing
            let y = startY + CGFloat(index) * verticalSpacing

            // Find parent: closest item above with lower level
            var parentIdx: Int? = 0 // default to root
            for j in stride(from: index - 1, through: 0, by: -1) {
                if outline[j].level < item.level {
                    parentIdx = j + 1 // +1 because root is at index 0
                    break
                }
            }

            positioned.append(PositionedNode(title: item.title, level: item.level, x: x, y: y, parentIndex: parentIdx))
        }

        return positioned
    }

    private func nodeSize(_ level: Int) -> CGFloat {
        switch level {
        case 0: return 14
        case 1: return 13
        case 2: return 12
        default: return 11
        }
    }

    private func nodeColor(_ level: Int) -> Color {
        switch level {
        case 0: return .blue
        case 1: return .purple
        case 2: return .orange
        case 3: return .green
        case 4: return .pink
        default: return .gray
        }
    }
}

// Scroll gesture extension for zoom
extension View {
    func onScrollGesture(action: @escaping (CGFloat) -> Void) -> some View {
        self.background(ScrollDetector(action: action))
    }
}

struct ScrollDetector: NSViewRepresentable {
    let action: (CGFloat) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = ScrollCaptureView()
        view.action = action
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

class ScrollCaptureView: NSView {
    var action: ((CGFloat) -> Void)?

    override func scrollWheel(with event: NSEvent) {
        // Any scroll wheel event triggers zoom
        action?(event.scrollingDeltaY)
    }
}
