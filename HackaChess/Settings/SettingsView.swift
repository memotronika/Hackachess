//
//  SettingsView.swift
//  HackaChess
//


import SwiftUI

struct SettingsView: View {

    var body: some View {
        List {
            Section {
                row(.themes, "paintpalette", AppL10n.moreThemes.localized)
                row(.language, "globe", AppL10n.moreLanguage.localized)
            }
            Section(AppL10n.moreAbout.localized) {
                row(.licenses, "doc.text", AppL10n.moreLicenses.localized)
            }
        }
        .navigationTitle(AppL10n.moreSettings.localized)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ route: SettingsRoute, _ icon: String, _ title: String) -> some View {
        NavigationLink(value: route) {
            Label(title, systemImage: icon)
        }
        .accessibilityIdentifier("settings.\(String(describing: route))")
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
