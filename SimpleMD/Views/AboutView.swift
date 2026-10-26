import SwiftUI

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 16) {
                    Image(systemName: "doc.richtext")
                        .font(.system(size: 48))
                        .foregroundColor(.accentColor)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("SimpleMD")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("Visualizador e Editor de Markdown para macOS")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Versão 1.0")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.bottom, 8)

                Divider()

                ShortcutsReferenceView()

                Divider()

                // Features
                featureSection("Funcionalidades", items: [
                    ("doc.badge.plus", "Abrir e editar arquivos .md com preview em tempo real"),
                    ("star.fill", "Favoritar arquivos para acesso rápido na sidebar"),
                    ("clock", "Histórico de arquivos recentes"),
                    ("rectangle.split.2x1", "Editor split-view com preview ao vivo"),
                    ("rectangle.topthird.inset.filled", "Multi-abas para trabalhar com vários arquivos"),
                    ("paintbrush", "Syntax highlighting no editor"),
                    ("list.bullet.indent", "Outline/TOC com navegação por headings"),
                    ("magnifyingglass", "Busca global por nome de arquivo na sidebar"),
                    ("arrow.triangle.2.circlepath", "Auto-save automático a cada 30 segundos"),
                    ("arrow.up.doc", "Exportar como PDF"),
                    ("printer", "Imprimir documento renderizado"),
                    ("hand.draw", "Drag & drop de arquivos .md"),
                    ("character.cursor.ibeam", "Indicador de linha e coluna no editor"),
                    ("textformat.size", "Zoom ajustável no preview e editor"),
                    ("macwindow.on.rectangle", "Suporte a múltiplas janelas"),
                ])
            }
            .padding(32)
        }
        .frame(width: 520, height: 620)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Feature Section

    @ViewBuilder
    private func featureSection(_ title: String, items: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedStringKey(title))
                .font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(items, id: \.1) { icon, description in
                    HStack(spacing: 10) {
                        Image(systemName: icon)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .frame(width: 20)

                        Text(LocalizedStringKey(description))
                            .font(.system(size: 13))
                    }
                }
            }
        }
    }
}
