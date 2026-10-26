import SwiftUI

struct SnippetsView: View {
    let onInsert: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    private let snippets: [(name: String, icon: String, content: String)] = [
        ("README", "doc.text", """
        # Projeto

        ## Descrição
        Breve descrição do projeto.

        ## Instalação
        ```bash
        npm install
        ```

        ## Uso
        ```bash
        npm start
        ```

        ## Contribuição
        1. Faça um fork
        2. Crie uma branch (`git checkout -b feature/nova`)
        3. Commit suas mudanças (`git commit -am 'Add feature'`)
        4. Push (`git push origin feature/nova`)
        5. Abra um Pull Request

        ## Licença
        MIT
        """),
        ("Ata de Reunião", "person.3", """
        # Ata de Reunião

        **Data:** \(Date().formatted(date: .numeric, time: .omitted))
        **Participantes:**
        - Nome 1
        - Nome 2

        ## Pauta
        1. Item 1
        2. Item 2

        ## Decisões
        - [ ] Ação 1 — Responsável
        - [ ] Ação 2 — Responsável

        ## Próximos passos
        -
        """),
        ("Tabela", "tablecells", """
        | Coluna 1 | Coluna 2 | Coluna 3 |
        |----------|----------|----------|
        | Valor 1  | Valor 2  | Valor 3  |
        | Valor 4  | Valor 5  | Valor 6  |
        """),
        ("Diagrama Mermaid", "arrow.triangle.branch", """
        ```mermaid
        graph TD
            A[Início] --> B{Decisão}
            B -->|Sim| C[Ação 1]
            B -->|Não| D[Ação 2]
            C --> E[Fim]
            D --> E
        ```
        """),
        ("Equação Math", "function", """
        A equação de Einstein:

        $$E = mc^2$$

        Integral:

        $$\\int_{0}^{\\infty} e^{-x^2} dx = \\frac{\\sqrt{\\pi}}{2}$$
        """),
        ("Checklist", "checklist", """
        ## Tarefas

        - [ ] Tarefa 1
        - [ ] Tarefa 2
        - [x] Tarefa concluída
        - [ ] Tarefa 4
        """),
        ("Bloco de Notas", "note.text", """
        # Notas

        > 💡 **Dica:** Use este template para anotações rápidas.

        ## Pontos importantes
        -

        ## Links úteis
        - [Link 1](url)

        ## A fazer
        - [ ] Item
        """),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Inserir Template")
                .font(.headline)
                .padding(.bottom, 4)

            ScrollView {
                VStack(spacing: 4) {
                    ForEach(snippets, id: \.name) { snippet in
                        Button(action: {
                            onInsert(snippet.content)
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: snippet.icon)
                                    .frame(width: 24)
                                    .foregroundColor(.accentColor)
                                Text(LocalizedStringKey(snippet.name))
                                    .font(.body)
                                Spacer()
                                Image(systemName: "plus.circle")
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .padding(20)
        .frame(width: 350, height: 400)
    }
}
