//
//  BotPickerViewModel.swift
//  BotsPresentation
//

import Foundation
import Observation
import BotsDomain

/// Список соперников: уровни, звёзды, отложенная партия и вход в партию.
@MainActor
@Observable
public final class BotPickerViewModel {

    // MARK: - Состояние

    public private(set) var progress = BotProgress()
    public private(set) var activeGame: BotGameSnapshot?

    /// Открытая карточка бота
    public var cardBot: Bot?
    public var isCustomCardPresented = false

    /// Рейтинг на ползунке свободного соперника
    public var customElo = 800

    /// Идущая партия. Создаётся один раз при входе и живёт, пока открыт экран
    /// партии: пересборка экрана не должна пересоздавать партию.
    public private(set) var game: BotGameViewModel?

    /// Партии вслепую: без доски, ход набирается записью
    public let isBlindfold: Bool

    /// Уровни с готовыми ботами. Вслепую их нет: соперник только свободный,
    /// силу задаёт игрок.
    public var levels: [BotLevel] { isBlindfold ? [] : BotCatalogue.levels }

    /// Бот отложенной партии. Свободный собирается из сохранённого рейтинга.
    public var resumableBot: Bot? {
        guard let bot = activeGame.flatMap(BotCatalogue.bot(for:)) else { return nil }
        // вслепую соперник только свободный
        return isBlindfold && !bot.isCustom ? nil : bot
    }

    // MARK: - Зависимости

    private let store: BotProgressStore
    private let engine: BotEngine
    private let recorder: BotGameRecorder
    private let router: BotsRouting

    public init(
        store: BotProgressStore,
        engine: BotEngine,
        recorder: BotGameRecorder = NoBotGameRecorder(),
        isBlindfold: Bool = false,
        router: BotsRouting
    ) {
        self.isBlindfold = isBlindfold
        self.store = store
        self.engine = engine
        self.recorder = recorder
        self.router = router
    }

    // MARK: - Действия

    public func reload() async {
        progress = await store.progress()
        activeGame = await store.activeGame()
    }

    public func close() {
        router.closeBots()
    }

    public func isUnlocked(_ level: BotLevel) -> Bool {
        progress.isUnlocked(levelIndex: level.index)
    }

    /// Сколько чистых побед есть и сколько нужно на предыдущем уровне,
    /// чтобы открыть этот.
    public func unlockProgress(for level: BotLevel) -> (done: Int, needed: Int) {
        guard let previous = BotCatalogue.level(at: level.index - 1) else { return (0, 0) }
        return (progress.cleanWins(in: previous), previous.cleanWinsToUnlock)
    }

    public func stars(for bot: Bot) -> Int {
        progress.stars(for: bot.id)
    }

    /// Начать партию. Если открыт тот же бот той же стороной, что и в отложенной
    /// партии, — она продолжается; иначе начинается новая, а прежняя стирается
    /// при первом сохранении.
    public func play(_ bot: Bot, userIsWhite: Bool) {
        cardBot = nil
        isCustomCardPresented = false

        let snapshot = resumableSnapshot(bot: bot, userIsWhite: userIsWhite)
            ?? .new(bot: bot, userIsWhite: userIsWhite)
        game = BotGameViewModel(bot: bot, snapshot: snapshot, engine: engine, store: store, recorder: recorder)
    }

    public func playCustom(userIsWhite: Bool) {
        play(.custom(elo: customElo), userIsWhite: userIsWhite)
    }

    public func resume() {
        guard let activeGame, let bot = resumableBot else { return }
        play(bot, userIsWhite: activeGame.userIsWhite)
    }

    /// Экран партии закрыт — звёзды и отложенная партия могли измениться.
    public func gameClosed() {
        game = nil
        Task { await reload() }
    }

    // MARK: - Внутреннее

    private func resumableSnapshot(bot: Bot, userIsWhite: Bool) -> BotGameSnapshot? {
        guard let activeGame,
              activeGame.botID == bot.id,
              activeGame.userIsWhite == userIsWhite,
              activeGame.customElo == (bot.isCustom ? bot.elo : nil) else { return nil }
        return activeGame
    }
}
