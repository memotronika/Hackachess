//
//  HomeView.swift
//  HackaChess
//


import SwiftUI

/// Главный экран: режимы игры и вход в настройки
struct HomeView: View {
    let onSelect: (GameMode) -> Void

    var body: some View {
        List(GameMode.allCases) { mode in
            Button {
                onSelect(mode)
            } label: {
                HStack(spacing: 16) {
                    Image(systemName: mode.icon)
                        .font(.system(size: 28))
                        .frame(width: 48, height: 48)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(mode.title)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(mode.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("home.\(mode.rawValue)")
        }
        .navigationTitle("HackaChess")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: SettingsRoute.settings) {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel(AppL10n.moreSettings.localized)
                .accessibilityIdentifier("home.settings")
            }
        }
    }
}

#Preview {
    NavigationStack {
        HomeView { _ in }
    }
}
