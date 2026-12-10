//
//  BlindfoldBotStore.swift
//  BotsDomain
//

import Foundation

/// Прогресс для партий вслепую.
///
/// Уровни и звёзды читаются из обычного прогресса, чтобы открытые соперники
/// были те же. Победы вслепую звёзд не дают, а отложенная партия хранится
/// отдельно (`games`) и не стирает отложенную партию на доске.
public struct BlindfoldBotStore: BotProgressStore {

    private let base: BotProgressStore
    private let games: BotProgressStore

    public init(base: BotProgressStore, games: BotProgressStore) {
        self.base = base
        self.games = games
    }

    public func progress() async -> BotProgress { await base.progress() }

    public func record(botID: String, stars: Int) async {}

    public func activeGame() async -> BotGameSnapshot? { await games.activeGame() }

    public func setActiveGame(_ snapshot: BotGameSnapshot?) async { await games.setActiveGame(snapshot) }
}
