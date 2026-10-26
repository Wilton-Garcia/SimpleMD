# Contexto e Instruções do Projeto: Native macOS Markdown Viewer

Você é um desenvolvedor especialista em Swift, SwiftUI e arquitetura de software para macOS (Apple Human Interface Guidelines).
Sua tarefa é implementar uma aplicação nativa de visualização de arquivos Markdown (.md) para macOS com foco em simplicidade, leveza e estética nativa do ecossistema Apple (similar ao Preview/Adobe Reader, mas focado exclusivamente em leitura de Markdown).

---

## 1. Arquitetura do Sistema
O projeto deve seguir estritamente o padrão **MVVM (Model-View-ViewModel)** com separação clara de responsabilidades:

- **Models:** Representação dos dados de arquivo, favoritos e recentes.
- **ViewModels:** Gerenciamento do estado da UI, regras de negócio e manipulação de arquivos.
- **Services/Managers:** Serviços desacoplados para manipulação do File System, persistência de dados (Recent/Favorites) e parsing de Markdown.
- **Views:** Componentes de interface utilizando SwiftUI nativo do macOS.

---

## 2. Requisitos de Funcionalidades

1. **Abrir Arquivo (`Open File`):**
   - Utilizar `NSOpenPanel` ou `fileImporter` do SwiftUI para permitir ao usuário selecionar arquivos `.md` ou `.markdown`.
   - Carregar e renderizar o conteúdo do arquivo na área principal.

2. **Fechar Arquivo (`Close File`):**
   - Ação de fechar o arquivo atualmente aberto, retornando a UI para uma tela de boas-vindas (*Empty State*) elegante.

3. **Arquivos Recentes (`Recent Files`):**
   - Salvar o histórico dos últimos arquivos abertos utilizando `UserDefaults` (armazenando os caminhos/URLs com Security-Scoped Bookmarks se necessário para Sandbox).
   - Permitir reabrir arquivos da lista de recentes.
   - Permitir limpar o histórico de recentes.

4. **Arquivos Favoritos (`Favorite Files`):**
   - Marcar/desmarcar o arquivo atualmente aberto como favorito (ícone de estrela no Toolbar).
   - Manter uma lista persistente de arquivos favoritos para acesso rápido através da barra lateral (*Sidebar*).

5. **Visualização de Markdown:**
   - Renderização limpa e legível usando `AttributedString(markdown:)` nativo do Swift ou integração com renderizador leve.
   - Suporte a títulos, listas, blocos de código, negrito, itálico e links.

---

## 3. Design e Interface Gráfica (macOS Human Interface Guidelines)

- Utilizar **`NavigationSplitView`** com três seções ou duas seções (Sidebar + Conteúdo Principal).
- **Sidebar:**
  - Seção "Favoritos" com ícones de pasta/estrela nativos do SF Symbols.
  - Seção "Recentes" organizados cronologicamente.
  - Botão visível para "Abrir Novo Arquivo".
- **Toolbar Superior:**
  - Botão de Alternar Sidebar.
  - Título do arquivo atual.
  - Botão de Favoritar (Estrela toggle).
  - Botão de Fechar Arquivo.
- **Área do Leitor:**
  - Layout limpo, centralizado, com espaçamento adequado (margens de leitura confortáveis).
  - Suporte ao Dark Mode e Light Mode nativos do macOS.

---

## 4. Requisitos de Código e Testes Unitários

- **Linguagem:** Swift 5.9+ (usar `@Observable` macro se aplicável ou `ObservableObject`).
- **Concorrência:** Usar `async/await` para operações de leitura e carregamento de dados.
- **Testes Unitários (XCTest):**
  - Escrever testes para `RecentFilesManager` (adicionar, remover, limitar tamanho do histórico).
  - Escrever testes para `FavoritesManager` (adicionar, remover, checar se é favorito).
  - Escrever testes para o `DocumentViewModel` (fluxos de abrir, fechar e tratar falhas de leitura).

---

## 5. Estrutura de Arquivos Esperada

Por favor, gere o código dividido nas seguintes estruturas organizadas:

1. `Models/MarkdownDocument.swift`
2. `Services/BookmarkManager.swift` (gerenciamento de URLs e persistência em UserDefaults)
3. `Services/FavoritesManager.swift`
4. `Services/RecentFilesManager.swift`
5. `ViewModels/DocumentViewModel.swift`
6. `Views/SidebarView.swift`
7. `Views/MarkdownContentView.swift`
8. `Views/MainView.swift`
9. `Tests/DocumentViewModelTests.swift`
10. `Tests/FavoritesManagerTests.swift`

---

## Instruções de Geração
Comece implementando os **Models e Services de Persistência**, seguidos pelos **ViewModels**, as **Views SwiftUI**, e por fim a suíte de **Testes Unitários**. Certifique-se de que o código seja limpo, documentado e pronto para compilar no Xcode.