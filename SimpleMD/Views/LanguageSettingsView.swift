import SwiftUI

struct LanguageSettingsView: View {
    @AppStorage("appLanguage") private var appLanguage: String = "system"
    @State private var showRestartAlert = false

    private let languages: [(id: String, name: String, flag: String)] = [
        ("system", "Sistema (Automático)", "🌐"),
        ("pt-BR", "Português (Brasil)", "🇧🇷"),
        ("en", "English", "🇺🇸"),
        ("es", "Español", "🇪🇸"),
        ("fr", "Français", "🇫🇷"),
        ("it", "Italiano", "🇮🇹"),
        ("de", "Deutsch", "🇩🇪"),
        ("ja", "日本語", "🇯🇵"),
        ("zh-Hans", "简体中文", "🇨🇳"),
        ("ko", "한국어", "🇰🇷"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Idioma / Language")
                .font(.headline)

            Text("Selecione o idioma da interface do SimpleMD.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: 2) {
                ForEach(languages, id: \.id) { lang in
                    LanguageRow(
                        flag: lang.flag,
                        name: lang.name,
                        isSelected: appLanguage == lang.id
                    ) {
                        let previous = appLanguage
                        appLanguage = lang.id
                        applyLanguage(lang.id)
                        if previous != lang.id {
                            showRestartAlert = true
                        }
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .controlBackgroundColor)))

            if showRestartAlert {
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.orange)
                        Text("Reinicie o app para aplicar o novo idioma.")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }

                    Button(action: {
                        AppDelegate.restartApp()
                    }) {
                        Label("Reiniciar Agora", systemImage: "arrow.clockwise.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                }
                .padding(.top, 4)
            }

            Spacer()
        }
        .padding(24)
        .frame(width: 380, height: 460)
    }

    private func applyLanguage(_ languageId: String) {
        if languageId == "system" {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.set([languageId], forKey: "AppleLanguages")
        }
        UserDefaults.standard.synchronize()
    }
}

struct LanguageRow: View {
    let flag: String
    let name: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(flag)
                    .font(.title3)
                Text(LocalizedStringKey(name))
                    .font(.body)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        .cornerRadius(6)
    }
}
