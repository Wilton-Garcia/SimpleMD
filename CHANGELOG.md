# Changelog

Todas as mudanças relevantes do SimpleMD estão documentadas aqui.
Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

## [1.1.0] - 2026-10-26

### Corrigido
- **Idioma:** o app sempre abria em inglês em macOS em português, porque o pacote `pt-BR` não era gerado. Agora todos os idiomas (pt-BR, en, es, fr, it, de, ja, zh-Hans e ko) são compilados no bundle e o idioma do sistema é respeitado.
- **Idioma:** o botão "Reiniciar Agora" passou a usar `NSWorkspace` (antes dependia de `/usr/bin/open`, frágil dentro do sandbox).
- **Tradução:** ~50 textos estavam no catálogo sem tradução (ex.: "Grupos" na sidebar). Todos foram traduzidos para os 5 idiomas.
- **Idiomas misturados:** mensagens de erro, títulos de janelas, textos da janela "Sobre", nomes de templates, placeholders de formatação, tooltips e barra de busca agora passam pelo String Catalog.
- **Exportar PDF:** exportava apenas a primeira página. Agora o documento inteiro é paginado, evitando cortar blocos ao meio quando possível.
- **Exportar PDF:** o PDF sempre usa fundo claro (mesmo em dark mode) e inclui imagens locais.
- **Exportar PDF:** falhas na exportação agora exibem um alerta em vez de falharem silenciosamente.
- **Índice (TOC):** os links gerados não funcionavam ao clicar. Os headings do preview agora recebem `id` e links `#âncora` rolam a página.
- **Índice (TOC) e Outline:** o cálculo do slug agora é único e suporta acentos e headings repetidos (`uso`, `uso-1`, `uso-2`).

### Adicionado
- **Novos idiomas:** 日本語 (japonês), 简体中文 (chinês mandarim simplificado) e 한국어 (coreano), com todas as ~190 strings da interface, da Ajuda e das mensagens de erro traduzidas. Já aparecem no seletor de idioma (a janela foi ampliada para caber os 9 idiomas).
- **Menu Ajuda** (antes vazio): "Ajuda do SimpleMD" (⌘?) abre uma janela com guias por tópico (Primeiros passos, Edição, Organização, Conteúdo avançado, Apresentação e visualizações, Exportar e compartilhar, Idiomas e Atalhos de teclado) e "Atalhos de teclado" abre direto na tabela de atalhos.
- A tabela de atalhos agora é um componente único, compartilhado entre a janela "Sobre" e a Ajuda, e inclui os atalhos mais recentes (modo foco, busca regex, templates, abrir URL, copiar como HTML).
- Testes para localização (bundle e traduções, incluindo todo o conteúdo da Ajuda), âncoras do TOC/Outline e paginação do PDF (30 testes no total).

## [1.0.0] - 2026-07-22

### Adicionado

**Arquivos**
- Abrir arquivos `.md`/`.markdown` (um ou vários), novo arquivo, salvar, salvar como, renomear e fechar aba.
- Abrir a partir de uma URL remota (arquivo raw).
- Arrastar e soltar arquivos `.md` na janela.
- Associação de arquivos `.md` no macOS (duplo clique abre no SimpleMD).
- Auto-save a cada 30 segundos (com alternância na barra de status).

**Leitura**
- Preview renderizado com `marked.js` (GFM: tabelas, listas, tarefas, tachado, blocos de código).
- Dark mode e light mode automáticos, com estética nativa do macOS.
- Imagens locais (embutidas em base64) e remotas.
- Links externos, links relativos (abrem o `.md` no app ou o item no Finder) e wiki links `[[nota]]`.
- Busca no preview com ⌘F (barra inline).
- Zoom (⌘+ / ⌘- / ⌘0), modo foco (⌘⇧F) e impressão (⌘P).
- Checklists interativas.
- Equações com KaTeX, diagramas Mermaid e PlantUML.
- Preview mantém a posição de scroll ao editar.

**Edição**
- Editor com preview em tempo real (split view) e syntax highlighting.
- Scroll sincronizado entre editor e preview, com botão de cadeado para ligar/desligar.
- Atalhos de formatação: negrito, itálico, código, tachado, headings, link, imagem, bloco de código, citação e listas.
- Buscar e substituir no editor (barra nativa) e busca avançada com regex (⌘⌥H).
- Templates/snippets (README, ata de reunião, tabela, Mermaid, equação, checklist, notas).
- Indicador de linha e coluna.

**Organização**
- Multi-abas com reordenação por arrastar.
- Favoritos e arquivos recentes na sidebar.
- Grupos e subgrupos com drag & drop, menu de contexto e criação de arquivo direto no grupo.
- Workspace: abrir uma pasta como árvore de arquivos.
- Busca por nome de arquivo na sidebar.
- Outline com navegação por headings.

**Ferramentas**
- Exportar como PDF (⌘⇧E), copiar como HTML (⌘⌥C) e compartilhar.
- Gerar índice (TOC) automaticamente.
- Apresentação de slides (separados por `---`).
- Mapa mental dos headings (janela redimensionável, zoom por botões e scroll, arrastar para mover).
- Comparação lado a lado de dois arquivos.
- Contagem de palavras, caracteres, linhas e tempo de leitura.

**Interface e idiomas**
- Janela "Sobre" com atalhos e funcionalidades.
- String Catalog com Português (Brasil), English, Español, Français, Italiano e Deutsch.
- Seletor de idioma dentro do app.

**Arquitetura**
- MVVM com Models, Services (Bookmark, Recentes, Favoritos, Grupos, Renderer, PDF), ViewModels e Views em SwiftUI.
- Testes unitários para os managers e o `DocumentViewModel`.

### Corrigido durante o desenvolvimento
- Renderização em formato bruto: o parser manual foi trocado por `marked.js`.
- Crash do WebView no sandbox (entitlements de rede e leitura/escrita).
- Links relativos no preview geravam o erro `-50`.
- Imagens locais não carregavam por restrições do sandbox (agora embutidas em base64).
- Slides exibiam vários slides sobrepostos.
- Mapa mental: crash ao fechar a janela, cores inconsistentes e espaçamento apertado entre nós.
- Scroll sincronizado ignorava o estado do cadeado.
