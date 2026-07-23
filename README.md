# SimpleMD

SimpleMD é um editor e visualizador de Markdown para macOS, desenvolvido em SwiftUI. O app combina escrita, preview renderizado, organização de arquivos e ferramentas auxiliares para trabalhar com documentos Markdown locais ou remotos.

## Visão Geral

SimpleMD foi criado para editar, visualizar, organizar e exportar arquivos Markdown em uma interface nativa para macOS. Ele suporta múltiplas abas, preview ao vivo, favoritos, recentes, grupos, workspace de pastas, outline por títulos, modo foco, apresentação em slides, mapa mental, comparação entre arquivos, busca/substituição com Regex e exportação para PDF.

| Item | Detalhe |
| --- | --- |
| Plataforma | macOS |
| Interface | SwiftUI + AppKit onde necessário |
| Linguagem | Swift |
| Projeto | `SimpleMD.xcodeproj` |
| Scheme | `SimpleMD` |
| Versão | `1.0` |
| Bundle ID | `com.wiltongarcia.SimpleMD` |
| Target macOS | `26.2` |

## Funcionalidades

- Criação, abertura, edição, renomeação e salvamento de arquivos Markdown.
- Suporte a arquivos `.md`, `.markdown`, `.mdown`, `.mkd` e `.mkdn`.
- Múltiplas abas com indicador de alterações não salvas.
- Modo edição com editor Markdown e preview lado a lado.
- Modo leitura com preview em tela cheia dentro da janela principal.
- Auto-save configurável, executado periodicamente para abas modificadas.
- Preview renderizado com suporte a GitHub Flavored Markdown.
- Syntax highlighting no editor para títulos, negrito, itálico, código, links e citações.
- Zoom do editor e do preview.
- Scroll sincronizado entre editor e preview.
- Outline automático a partir dos headings do documento.
- Navegação por linha no editor e por âncora no preview a partir do outline.
- Favoritos e lista de arquivos recentes.
- Grupos e subgrupos para organizar documentos.
- Workspace para navegar por uma pasta local com arquivos Markdown.
- Drag and drop de arquivos Markdown para abrir ou adicionar a grupos.
- Inserção rápida de formatações Markdown.
- Templates/snippets predefinidos.
- Geração automática de índice.
- Busca e substituição simples ou com Regex.
- Comparação visual com outro arquivo Markdown.
- Modo foco para leitura/escrita sem distrações.
- Modo apresentação, dividindo slides por `---`.
- Mapa mental gerado a partir da estrutura de headings.
- Cópia do documento renderizado como HTML.
- Compartilhamento do arquivo pelo sistema do macOS.
- Abertura de Markdown remoto a partir de URL raw.
- Exportação para PDF.
- Janela "Sobre" e seletor de idioma.

## Renderização Markdown

O preview é gerado por `MarkdownRenderer`, que monta um documento HTML renderizado em `WKWebView`.

Recursos suportados:

- Markdown padrão e GitHub Flavored Markdown via `marked.js`.
- Tabelas, listas, listas de tarefas, blocos de código, citações e links.
- Imagens locais relativas ao arquivo Markdown, embutidas como Data URI para funcionar no sandbox.
- Mermaid em blocos de código `mermaid`.
- PlantUML em blocos `plantuml` ou `puml`, renderizado via serviço externo do PlantUML.
- Matemática com KaTeX usando `$...$`, `$$...$$`, `\(...\)` e `\[...\]`.
- Wiki links no formato `[[Página]]`.
- Estilos claros e escuros seguindo a aparência do sistema.

> Observação: Mermaid, KaTeX, marked.js e PlantUML usam recursos de rede/CDN durante a renderização.

## Atalhos

| Ação | Atalho |
| --- | --- |
| Novo arquivo | `Command + N` |
| Abrir arquivo | `Command + O` |
| Salvar | `Command + S` |
| Salvar como | `Command + Shift + S` |
| Fechar aba | `Command + W` |
| Alternar edição/leitura | `Command + E` |
| Modo foco | `Command + Shift + F` |
| Aumentar zoom | `Command + +` |
| Diminuir zoom | `Command + -` |
| Zoom padrão | `Command + 0` |
| Exportar como PDF | `Command + Shift + E` |
| Copiar como HTML | `Command + Option + C` |
| Inserir template | `Command + Shift + T` |
| Abrir URL | `Command + Shift + U` |
| Busca Regex | `Command + Option + H` |
| Imprimir | `Command + P` |
| Negrito | `Command + B` |
| Itálico | `Command + I` |
| Código inline | `Command + K` |
| Link | `Command + Shift + K` |
| Tachado | `Command + Shift + D` |
| Heading 1 | `Command + Shift + 1` |
| Heading 2 | `Command + Shift + 2` |
| Heading 3 | `Command + Shift + 3` |

## Estrutura do Projeto

```text
SimpleMD/
├── SimpleMD.xcodeproj
├── SimpleMD/
│   ├── Models/
│   ├── Services/
│   ├── ViewModels/
│   ├── Views/
│   ├── Assets.xcassets
│   ├── Info.plist
│   ├── Localizable.xcstrings
│   ├── SimpleMD.entitlements
│   ├── SimpleMDDebug.entitlements
│   └── SimpleMDApp.swift
├── SimpleMDTests/
└── SimpleMDUITests/
```

## Arquitetura

O app segue uma organização simples baseada em SwiftUI:

- `SimpleMDApp.swift`: ponto de entrada do app, menus, atalhos globais, notificações e janelas auxiliares.
- `ViewModels/DocumentViewModel.swift`: estado principal do app, abas, leitura/escrita de arquivos, favoritos, recentes, exportação, busca, TOC, slides e mapa mental.
- `Models/`: tipos de domínio como documentos, abas, outline, temas e grupos.
- `Services/`: persistência local, bookmarks de sandbox, renderização Markdown, exportação PDF e syntax highlighting.
- `Views/`: telas e componentes SwiftUI, incluindo sidebar, editor, preview, status bar, grupos, workspace, slides, mapa mental, diff e dialogs.

## Principais Componentes

| Arquivo | Responsabilidade |
| --- | --- |
| `DocumentViewModel.swift` | Coordena documentos abertos, abas, auto-save, favoritos, recentes e comandos do app. |
| `MarkdownRenderer.swift` | Converte Markdown em HTML estilizado para exibição no preview. |
| `MarkdownEditorView.swift` | Integra `NSTextView` ao SwiftUI para edição com syntax highlighting. |
| `MarkdownContentView.swift` | Hospeda o preview HTML em WebKit. |
| `PDFExporter.swift` | Renderiza o Markdown e gera PDF com `WKWebView.createPDF`. |
| `SidebarView.swift` | Exibe ações principais, busca, outline, grupos, favoritos, recentes e workspace. |
| `GroupsSectionView.swift` | Gerencia grupos, subgrupos e arquivos associados. |
| `WorkspaceView.swift` | Permite abrir uma pasta e navegar por arquivos Markdown. |
| `SlideshowView.swift` | Exibe apresentações geradas por separadores `---`. |
| `MindMapView.swift` | Visualiza a hierarquia dos headings como mapa mental. |
| `DiffView.swift` | Compara o documento atual com outro arquivo Markdown. |
| `Localizable.xcstrings` | Catálogo de strings localizadas do aplicativo. |

## Persistência e Sandbox

SimpleMD usa `UserDefaults` para manter dados leves de uso:

- Arquivos recentes.
- Favoritos.
- Grupos e subgrupos.
- Tags.
- Tema selecionado.
- Preferência de idioma.

Como o app usa App Sandbox, o acesso persistente a arquivos escolhidos pelo usuário é mantido por security-scoped bookmarks. As permissões declaradas incluem:

- Sandbox habilitado.
- Leitura e escrita em arquivos selecionados pelo usuário.
- Acesso de rede como cliente.

## Requisitos

- macOS compatível com o target configurado no projeto.
- Xcode com suporte ao SDK/target macOS `26.2`.
- Swift toolchain incluída no Xcode.

## Como Abrir no Xcode

1. Clone ou abra este repositório localmente.
2. Abra `SimpleMD.xcodeproj`.
3. Selecione o scheme `SimpleMD`.
4. Escolha um destino macOS.
5. Execute com `Command + R`.

## Build pela Linha de Comando

```sh
xcodebuild -project SimpleMD.xcodeproj -scheme SimpleMD -destination 'platform=macOS' build
```

## Testes

O projeto contém testes unitários com o framework `Testing` e testes de UI com `XCTest`.

Para executar todos os testes:

```sh
xcodebuild -project SimpleMD.xcodeproj -scheme SimpleMD -destination 'platform=macOS' test
```

Cobertura atual observada nos testes unitários:

- `RecentFilesManager`
- `FavoritesManager`
- estados iniciais do `DocumentViewModel`
- abertura de documentos
- falha ao abrir arquivo inexistente
- fechamento e troca de abas
- favoritos no documento ativo
- prevenção de abas duplicadas

## Fluxo Básico de Uso

1. Clique em "Abrir Arquivo" ou use `Command + O`.
2. Abra um arquivo Markdown local ou arraste um arquivo para a janela.
3. Use o botão de lápis/olho ou `Command + E` para alternar entre edição e leitura.
4. Edite com preview ao lado em modo edição.
5. Use o outline para navegar por seções do documento.
6. Marque arquivos importantes como favoritos.
7. Organize documentos em grupos ou abra uma pasta no Workspace.
8. Exporte para PDF quando precisar distribuir uma versão renderizada.

## Formatos de Markdown Especiais

Slides:

```md
# Slide 1

Conteúdo do primeiro slide.

---

# Slide 2

Conteúdo do segundo slide.
```

Mermaid:

````md
```mermaid
graph TD
    A[Início] --> B[Fim]
```
````

PlantUML:

````md
```plantuml
@startuml
Alice -> Bob: Olá
@enduml
```
````

Matemática:

```md
Inline: $E = mc^2$

Bloco:
$$
\int_0^1 x^2 dx
$$
```

Wiki links:

```md
Veja também [[Notas do Projeto]].
```

## Localização

O projeto usa `Localizable.xcstrings` como catálogo de localização. A linguagem de origem é `pt-BR`, com traduções presentes para idiomas como inglês, espanhol, francês, italiano e alemão em diversas strings.

O menu do app inclui a opção "Idioma..." para escolher a preferência de idioma. Quando necessário, o app aplica a preferência salva no lançamento.

## Desenvolvimento

Padrões principais do código:

- SwiftUI para composição da interface.
- AppKit quando necessário para APIs nativas do macOS, como `NSTextView`, `NSOpenPanel`, `NSSavePanel`, `NSWindow` e `NSSharingServicePicker`.
- WebKit para preview HTML e exportação PDF.
- `@MainActor` no view model principal para manter estado de UI consistente.
- `UserDefaults` para persistência simples.
- Security-scoped bookmarks para trabalhar corretamente no sandbox.

## Roadmap Sugerido

- Melhorar cobertura dos testes de UI.
- Adicionar testes para renderização Markdown, TOC, Regex e parsing de outline.
- Persistir workspace aberto entre sessões.
- Adicionar configurações visuais para temas no UI.
- Melhorar suporte offline para bibliotecas de renderização.
- Expandir recursos de exportação, como HTML ou imagem.

## Licença

Este projeto está licenciado sob a Creative Commons Attribution 4.0 International (`CC-BY-4.0`).

Consulte o arquivo [LICENSE](LICENSE) para o aviso de licença e o texto legal oficial em:

https://creativecommons.org/licenses/by/4.0/legalcode
