//
//  LanguageView.swift
//  HackaChess
//
//  «Настройки» → «Язык».
//

import SwiftUI

struct LanguageView: View {

    let store: AppLanguageStore

    /// nil — «Автоматически»
    private var options: [String?] { [nil] + AppLanguageStore.supported.map { Optional($0) } }

    var body: some View {
        List {
            Section {
                HStack {
                    Text(verbatim: selectedTitle)
                    Spacer()
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isSelected)
                .accessibilityIdentifier("language.selected")
            }

            Section {
                ForEach(options.filter { $0 != store.selected }, id: \.self) { option in
                    Button {
                        store.select(option)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: title(for: option))
                                .foregroundStyle(.primary)
                            Text(verbatim: subtitle(for: option))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("language.\(option ?? "auto")")
                }
            }
        }
        .navigationTitle(AppL10n.moreLanguage.localized)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Выбранный — на своём языке; приложение уже на нём, так что это и
    /// самоназвание. «Автоматически» — на языке приложения.
    private var selectedTitle: String {
        guard let selected = store.selected else { return AppL10n.languageAuto.localized }
        return AppLanguageStore.nativeName(of: selected)
    }

    /// Первая строка: название на языке приложения
    private func title(for option: String?) -> String {
        guard let option else { return AppL10n.languageAuto.localized }
        return AppLanguageStore.name(of: option, in: store.effective)
    }

    /// Вторая строка: самоназвание. У «Автоматически» — язык системы,
    /// на его же языке
    private func subtitle(for option: String?) -> String {
        AppLanguageStore.nativeName(of: option ?? store.systemLanguage)
    }
}

#Preview("Language") {
    NavigationStack {
        LanguageView(store: AppLanguageStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
    }
}
