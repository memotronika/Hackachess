//
//  RootView.swift
//  HackaChess
//


import SwiftUI
import ChessUI

/// Экраны настроек в стеке навигации
enum SettingsRoute: Hashable {
    case settings
    case themes
    case language
    case licenses
}

struct RootView: View {
    let dependencies: AppDependencies

    /// Живёт здесь, а не в стеке: после смены языка стек пересобирается,
    /// а пользователь остаётся на том же экране
    @State private var path: [SettingsRoute] = []
    @State private var activeMode: GameMode?

    var body: some View {
        NavigationStack(path: $path) {
            HomeView { activeMode = $0 }
                .navigationDestination(for: SettingsRoute.self) { route in
                    destination(route)
                }
        }
        .id(dependencies.language.version)
        .environment(\.locale, dependencies.language.locale)
        .fullScreenCover(item: $activeMode) { mode in
            if mode == .twoPlayers {
                TwoPlayersView(defaults: dependencies.defaults) { activeMode = nil }
                    .environment(\.locale, dependencies.language.locale)
            } else {
                BotsScreen(dependencies: dependencies, isBlindfold: mode.isBlindfold) { activeMode = nil }
            }
        }
        // тема доски для всех экранов, включая листы и полноэкранные режимы
        .environment(\.boardTheme, dependencies.boardThemes.theme)
    }

    @ViewBuilder
    private func destination(_ route: SettingsRoute) -> some View {
        switch route {
        case .settings: SettingsView()
        case .themes: ThemesView(store: dependencies.boardThemes)
        case .language: LanguageView(store: dependencies.language)
        case .licenses: LicensesView()
        }
    }
}

#Preview {
    RootView(dependencies: AppDependencies(defaults: UserDefaults(suiteName: "preview") ?? .standard))
}
