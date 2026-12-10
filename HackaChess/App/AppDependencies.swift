//
//  AppDependencies.swift
//  HackaChess
//


import Foundation
import ChessUI
import Engine
import BotsDomain
import BotsData
import BotsPresentation

/// Composition root: всё хранится на устройстве, аккаунта и сети нет.
@MainActor
final class AppDependencies {

    let boardThemes: BoardThemeStore
    let language: AppLanguageStore
    let defaults: UserDefaults

    private let boardProgress: BotProgressStore
    private let blindfoldGames: BotProgressStore
    private let engine: BotEngine = ArasanBotEngine(activity: .shared)

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        boardThemes = BoardThemeStore(defaults: defaults)
        language = AppLanguageStore(defaults: defaults)
        boardProgress = UserDefaultsBotProgressStore(defaults: defaults)
        blindfoldGames = UserDefaultsBotProgressStore(defaults: defaults, activeGameKey: "bots.blindfold.activeGame")
    }

    /// Хранилище режима. Вслепую — своя отложенная партия и без звёзд.
    func botStore(isBlindfold: Bool) -> BotProgressStore {
        isBlindfold ? BlindfoldBotStore(base: boardProgress, games: blindfoldGames) : boardProgress
    }

    func makeBotPickerViewModel(router: any BotsRouting, isBlindfold: Bool) -> BotPickerViewModel {
        BotPickerViewModel(
            store: botStore(isBlindfold: isBlindfold),
            engine: engine,
            isBlindfold: isBlindfold,
            router: router
        )
    }
}
