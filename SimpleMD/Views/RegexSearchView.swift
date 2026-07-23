import SwiftUI

/// Regex-powered find and replace panel.
struct RegexSearchView: View {
    @Binding var isPresented: Bool
    let onReplace: (String, String, Bool) -> Void

    @State private var searchPattern = ""
    @State private var replaceText = ""
    @State private var isRegex = true
    @State private var caseSensitive = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Busca Avançada (Regex)")
                .font(.headline)

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Padrão de busca…", text: $searchPattern)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 13, design: .monospaced))
            }

            HStack {
                Image(systemName: "arrow.right.arrow.left")
                    .foregroundColor(.secondary)
                TextField("Substituir por…", text: $replaceText)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 13, design: .monospaced))
            }

            HStack(spacing: 16) {
                Toggle("Regex", isOn: $isRegex)
                    .toggleStyle(.checkbox)
                Toggle("Case-sensitive", isOn: $caseSensitive)
                    .toggleStyle(.checkbox)
            }
            .font(.caption)

            HStack {
                Spacer()
                Button("Cancelar") {
                    isPresented = false
                }
                .keyboardShortcut(.escape)

                Button("Substituir Tudo") {
                    onReplace(searchPattern, replaceText, isRegex)
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(searchPattern.isEmpty)
                .keyboardShortcut(.return)
            }
        }
        .padding(20)
        .frame(width: 420)
    }
}
