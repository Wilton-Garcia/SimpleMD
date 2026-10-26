import Combine
import SwiftUI

enum HelpTopic: String, CaseIterable, Identifiable {
    case gettingStarted, editing, organization, advancedContent, views, export, languages, shortcuts

    var id: String { rawValue }

    /// Localization key (see Localizable.xcstrings).
    var title: String {
        switch self {
        case .gettingStarted: return "Primeiros passos"
        case .editing: return "Edição"
        case .organization: return "Organização"
        case .advancedContent: return "Conteúdo avançado"
        case .views: return "Apresentação e visualizações"
        case .export: return "Exportar e compartilhar"
        case .languages: return "Idiomas"
        case .shortcuts: return "Atalhos de teclado"
        }
    }

    var icon: String {
        switch self {
        case .gettingStarted: return "hand.wave"
        case .editing: return "pencil"
        case .organization: return "folder"
        case .advancedContent: return "function"
        case .views: return "rectangle.on.rectangle"
        case .export: return "square.and.arrow.up"
        case .languages: return "globe"
        case .shortcuts: return "command"
        }
    }

    /// Localization keys for each tip. The shortcuts topic renders its own reference table.
    var items: [String] {
        switch self {
        case .gettingStarted:
            return [
                "Abra um arquivo com ⌘O, arraste um .md para a janela ou crie um novo com ⌘N.",
                "Cada arquivo abre em uma aba. Arraste as abas para reordená-las.",
                "Clique no lápis da barra de ferramentas (ou use ⌘E) para alternar entre leitura e edição.",
                "Para abrir arquivos .md sempre no SimpleMD: no Finder, Obter Informações → Abrir com → Alterar Tudo…",
            ]
        case .editing:
            return [
                "No modo edição, o preview é atualizado em tempo real ao lado do editor.",
                "O cadeado da barra de ferramentas sincroniza a rolagem do editor com a do preview.",
                "Use ⌘F para buscar e substituir no editor, e ⌘⌥H para busca com expressões regulares.",
                "Insira modelos prontos em Visualizar → Inserir Template… (⌘⇧T).",
                "O auto-save grava as alterações a cada 30 segundos; ⌘S salva na hora.",
            ]
        case .organization:
            return [
                "Marque arquivos com a estrela da barra de ferramentas para encontrá-los em Favoritos.",
                "Crie Grupos e Subgrupos na sidebar e arraste arquivos ou abas para dentro deles.",
                "Clique com o botão direito em um grupo para renomear, criar subgrupos, criar arquivos ou adicionar o arquivo aberto.",
                "Em Workspace, abra uma pasta inteira como árvore de arquivos.",
                "O Outline lista os títulos do documento; clique em um deles para navegar até a seção.",
            ]
        case .advancedContent:
            return [
                "Equações: escreva $E = mc^2$ em linha ou $$ ... $$ em bloco (KaTeX).",
                "Diagramas: use blocos de código com a linguagem mermaid ou plantuml.",
                "Checklists (- [ ]) podem ser marcadas diretamente no preview.",
                "Links [[nota]] abrem o arquivo nota.md que estiver na mesma pasta.",
                "Imagens com caminho relativo (img/foto.png) são carregadas a partir da pasta do documento.",
            ]
        case .views:
            return [
                "Slides: separe os slides com uma linha --- e abra em Visualizar → Apresentação (Slides).",
                "O Mapa Mental mostra os títulos como um diagrama: use o scroll para dar zoom e arraste para mover.",
                "Comparar com Arquivo… mostra as diferenças entre dois documentos lado a lado.",
                "O Modo Foco (⌘⇧F) esconde tudo, exceto o texto.",
            ]
        case .export:
            return [
                "Exportar como PDF (⌘⇧E) gera um PDF com todas as páginas do documento.",
                "Copiar como HTML (⌘⌥C) copia o documento renderizado para a área de transferência.",
                "Imprimir (⌘P) fica no menu Arquivo; Compartilhar… fica no menu Visualizar.",
                "Gerar Índice (TOC) insere um sumário clicável no topo do documento.",
            ]
        case .languages:
            return [
                "Troque o idioma em SimpleMD → Idioma… e reinicie o app para aplicar.",
                "Idiomas disponíveis: Português, English, Español, Français, Italiano, Deutsch, 日本語, 简体中文 e 한국어.",
            ]
        case .shortcuts:
            return []
        }
    }
}

/// Lets menu commands open the Help window on a specific topic.
final class HelpNavigator: ObservableObject {
    @Published var selected: HelpTopic? = .gettingStarted
}

struct HelpView: View {
    @ObservedObject var navigator: HelpNavigator

    var body: some View {
        HStack(spacing: 0) {
            List(HelpTopic.allCases, selection: $navigator.selected) { topic in
                Label(LocalizedStringKey(topic.title), systemImage: topic.icon)
                    .tag(topic)
            }
            .listStyle(.sidebar)
            .frame(width: 220)

            Divider()

            ScrollView {
                content(for: navigator.selected ?? .gettingStarted)
            }
            .frame(maxWidth: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 700, minHeight: 460)
    }

    @ViewBuilder
    private func content(for topic: HelpTopic) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(LocalizedStringKey(topic.title))
                .font(.title)
                .fontWeight(.bold)

            if topic == .shortcuts {
                ShortcutsReferenceView()
            } else {
                ForEach(topic.items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 5))
                            .foregroundStyle(.secondary)
                            .padding(.top, 7)

                        Text(LocalizedStringKey(item))
                            .font(.system(size: 13))
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
