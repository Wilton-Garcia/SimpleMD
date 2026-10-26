import SwiftUI

/// Keyboard shortcut reference shared by the About window and the Help window.
struct ShortcutsReferenceView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            ShortcutSectionView(title: "Arquivos", items: [
                ("⌘ N", "Novo Arquivo"),
                ("⌘ O", "Abrir Arquivo"),
                ("⌘ S", "Salvar"),
                ("⌘ ⇧ S", "Salvar Como"),
                ("⌘ W", "Fechar Aba"),
                ("⌘ ⇧ E", "Exportar como PDF"),
                ("⌘ P", "Imprimir"),
            ])

            ShortcutSectionView(title: "Visualização", items: [
                ("⌘ E", "Alternar Modo Edição / Leitura"),
                ("⌘ ⇧ F", "Modo Foco"),
                ("⌘ +", "Aumentar Zoom"),
                ("⌘ −", "Diminuir Zoom"),
                ("⌘ 0", "Zoom Padrão"),
                ("⌘ F", "Buscar no Documento"),
                ("⌘ ⌥ H", "Busca Regex…"),
                ("⌘ ⇧ T", "Inserir Template…"),
                ("⌘ ⇧ U", "Abrir URL…"),
                ("⌘ ⌥ C", "Copiar como HTML"),
            ])

            ShortcutSectionView(title: "Formatação (modo edição)", items: [
                ("⌘ B", "Negrito"),
                ("⌘ I", "Itálico"),
                ("⌘ K", "Código Inline"),
                ("⌘ ⇧ D", "Tachado"),
                ("⌘ ⇧ 1", "Heading 1"),
                ("⌘ ⇧ 2", "Heading 2"),
                ("⌘ ⇧ 3", "Heading 3"),
                ("⌘ ⇧ K", "Link"),
            ])
        }
    }
}

private struct ShortcutSectionView: View {
    let title: String
    let items: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedStringKey(title))
                .font(.headline)

            VStack(spacing: 4) {
                ForEach(items, id: \.1) { shortcut, label in
                    HStack {
                        Text(shortcut)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.accentColor)
                            .frame(width: 80, alignment: .trailing)

                        Text(LocalizedStringKey(label))
                            .font(.system(size: 13))

                        Spacer()
                    }
                }
            }
        }
    }
}
