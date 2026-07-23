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

                // Shortcuts: Files
                shortcutSection("Arquivos", items: [
                    ("⌘ N", "Novo Arquivo"),
                    ("⌘ O", "Abrir Arquivo"),
                    ("⌘ S", "Salvar"),
                    ("⌘ ⇧ S", "Salvar Como"),
                    ("⌘ W", "Fechar Aba"),
                    ("⌘ ⇧ E", "Exportar como PDF"),
                    ("⌘ P", "Imprimir"),
                ])

                // Shortcuts: View
                shortcutSection("Visualização", items: [
                    ("⌘ E", "Alternar Modo Edição / Leitura"),
                    ("⌘ +", "Aumentar Zoom"),
                    ("⌘ −", "Diminuir Zoom"),
                    ("⌘ 0", "Zoom Padrão"),
                    ("⌘ F", "Buscar no Documento"),
                ])

                // Shortcuts: Formatting
                shortcutSection("Formatação (modo edição)", items: [
                    ("⌘ B", "Negrito"),
                    ("⌘ I", "Itálico"),
                    ("⌘ K", "Código Inline"),
                    ("⌘ ⇧ D", "Tachado"),
                    ("⌘ ⇧ 1", "Heading 1"),
                    ("⌘ ⇧ 2", "Heading 2"),
                    ("⌘ ⇧ 3", "Heading 3"),
                    ("⌘ ⇧ K", "Link"),
                ])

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

    // MARK: - Shortcut Section

    @ViewBuilder
    private func shortcutSection(_ title: String, items: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            VStack(spacing: 4) {
                ForEach(items, id: \.1) { shortcut, label in
                    HStack {
                        Text(shortcut)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.accentColor)
                            .frame(width: 80, alignment: .trailing)

                        Text(label)
                            .font(.system(size: 13))

                        Spacer()
                    }
                }
            }
        }
    }

    // MARK: - Feature Section

    @ViewBuilder
    private func featureSection(_ title: String, items: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(items, id: \.1) { icon, description in
                    HStack(spacing: 10) {
                        Image(systemName: icon)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .frame(width: 20)

                        Text(description)
                            .font(.system(size: 13))
                    }
                }
            }
        }
    }
}
