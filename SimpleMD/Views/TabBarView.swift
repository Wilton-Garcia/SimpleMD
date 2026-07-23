import SwiftUI
import UniformTypeIdentifiers

struct TabBarView: View {
    @ObservedObject var viewModel: DocumentViewModel
    @State private var draggingTabId: UUID?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(viewModel.tabs) { tab in
                    TabItemView(
                        tab: tab,
                        isActive: tab.id == viewModel.activeTabId,
                        onSelect: { viewModel.selectTab(tab.id) },
                        onClose: { viewModel.closeTab(tab.id) }
                    )
                    .onDrag {
                        draggingTabId = tab.id
                        return NSItemProvider(object: tab.url.path as NSString)
                    }
                    .onDrop(of: [.utf8PlainText], delegate: TabDropDelegate(
                        tabId: tab.id,
                        viewModel: viewModel,
                        draggingTabId: $draggingTabId
                    ))
                }
            }
        }
        .frame(height: 32)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .bottom) {
            Divider()
        }
    }
}

/// Handles reordering tabs via drag & drop.
struct TabDropDelegate: DropDelegate {
    let tabId: UUID
    let viewModel: DocumentViewModel
    @Binding var draggingTabId: UUID?

    func performDrop(info: DropInfo) -> Bool {
        draggingTabId = nil
        return true
    }

    func dropEntered(info: DropInfo) {
        guard let dragging = draggingTabId, dragging != tabId else { return }
        guard let fromIndex = viewModel.tabs.firstIndex(where: { $0.id == dragging }),
              let toIndex = viewModel.tabs.firstIndex(where: { $0.id == tabId }) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            viewModel.tabs.move(fromOffsets: IndexSet(integer: fromIndex), toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}

struct TabItemView: View {
    let tab: DocumentTab
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(tab.hasUnsavedChanges ? Color.accentColor : Color.clear)
                .frame(width: 6, height: 6)

            Text(tab.name)
                .font(.system(size: 12))
                .lineLimit(1)
                .foregroundColor(isActive ? .primary : .secondary)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.secondary)
                    .frame(width: 14, height: 14)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(isHovering || isActive ? 1 : 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isActive ? Color(nsColor: .controlBackgroundColor) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(isActive ? Color(nsColor: .separatorColor) : Color.clear, lineWidth: 0.5)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
