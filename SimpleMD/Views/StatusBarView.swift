import SwiftUI

struct StatusBarView: View {
    @ObservedObject var viewModel: DocumentViewModel

    var body: some View {
        HStack(spacing: 16) {
            // Word/char counts
            Group {
                Label("\(viewModel.wordCount) palavras", systemImage: "text.word.spacing")
                Text("·")
                Label("\(viewModel.charCount) caracteres", systemImage: "character")
                Text("·")
                Label("\(viewModel.lineCount) linhas", systemImage: "list.number")
            }

            Spacer()

            // Cursor position (when editing)
            if viewModel.isEditing {
                Text("Ln \(viewModel.cursorLine), Col \(viewModel.cursorColumn)")
            }

            // Zoom indicator
            if viewModel.zoomLevel != 1.0 {
                Text("\(Int(viewModel.zoomLevel * 100))%")
            }

            // Auto-save indicator
            Image(systemName: viewModel.isAutoSaveEnabled ? "arrow.triangle.2.circlepath" : "arrow.triangle.2.circlepath.circle")
                .foregroundColor(viewModel.isAutoSaveEnabled ? .green : .secondary)
                .help(viewModel.isAutoSaveEnabled ? LocalizedStringKey("Auto-save ativo") : LocalizedStringKey("Auto-save desativado"))
                .onTapGesture { viewModel.toggleAutoSave() }
        }
        .font(.system(size: 11))
        .foregroundColor(.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 5)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .top) { Divider() }
    }
}
