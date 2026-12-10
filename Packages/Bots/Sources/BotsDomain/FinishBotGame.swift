//
//  FinishBotGame.swift
//  BotsDomain
//

import Foundation

/// Зачёт законченной партии: звёзды за победу и снятие отложенной партии.
public struct FinishBotGame: Sendable {

    private let store: BotProgressStore
    private let recorder: BotGameRecorder

    public init(store: BotProgressStore, recorder: BotGameRecorder) {
        self.store = store
        self.recorder = recorder
    }

    /// Свободный соперник звёзд не даёт: его силу выбрал сам игрок,
    /// и засчитывать победу над ней значило бы открывать уровни
    /// выкруткой ползунка на минимум.
    public func callAsFunction(_ outcome: BotGameOutcome, bot: Bot, snapshot: BotGameSnapshot) async {
        if case .userWon(let stars) = outcome, !bot.isCustom {
            await store.record(botID: bot.id, stars: stars)
        }
        await store.setActiveGame(nil)
        await recorder.gameFinished(snapshot, bot: bot, outcome: outcome)
    }
}
