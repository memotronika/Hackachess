//
//  PreviewSupport.swift
//  BotsPresentation
//
//  Заглушки зависимостей для превью. В сборку релиза не попадают.
//

#if DEBUG
import Foundation
import ChessCore
import BotsDomain

/// Прогресс в памяти: два бота пройдены, одна отложенная партия
actor PreviewBotProgressStore: BotProgressStore {
    private var stored = BotProgress(stars: ["0-timka": 5, "0-mila": 3])
    private var active: BotGameSnapshot? = BotGameSnapshot(
        botID: "0-senya",
        userIsWhite: true,
        moves: ["e2e4", "e7e5"]
    )

    func progress() async -> BotProgress { stored }
    func record(botID: String, stars: Int) async { stored.record(botID: botID, stars: stars) }
    func activeGame() async -> BotGameSnapshot? { active }
    func setActiveGame(_ snapshot: BotGameSnapshot?) async { active = snapshot }
}

/// Движок, который всегда предлагает первый допустимый ход
struct PreviewBotEngine: BotEngine {
    func prepare() async throws {}

    private func firstLegalMove(after moves: [UCIMove]) -> UCIMove? {
        let game = ChessGame()
        for move in moves {
            _ = game.makeMove(from: move.from, to: move.to, promotion: move.promotion)
        }
        guard let (from, targets) = game.allLegalMoves.first(where: { !$0.value.isEmpty }),
              let to = targets.first else { return nil }
        return UCIMove(from: from, to: to)
    }

    func hint(after moves: [UCIMove], thinkTime: Duration) async -> UCIMove? {
        firstLegalMove(after: moves)
    }

    func candidates(after moves: [UCIMove], depth: Int, count: Int) async -> [BotScoredMove] {
        firstLegalMove(after: moves).map { [BotScoredMove(move: $0, score: 0)] } ?? []
    }

    func score(after moves: [UCIMove], depth: Int) async -> Int? { 0 }

    func bestMove(after moves: [UCIMove], thinkTime: Duration) async -> UCIMove? {
        firstLegalMove(after: moves)
    }

    func lend() async {}

    func release() async {}
}

@MainActor
final class PreviewBotsRouter: BotsRouting {
    func closeBots() {}
}

extension BotPickerViewModel {
    static func preview() -> BotPickerViewModel {
        BotPickerViewModel(
            store: PreviewBotProgressStore(),
            engine: PreviewBotEngine(),
            router: PreviewBotsRouter()
        )
    }
}

extension BotGameViewModel {
    static func preview() -> BotGameViewModel {
        let bot = BotCatalogue.all[7]
        return BotGameViewModel(
            bot: bot,
            snapshot: .new(bot: bot, userIsWhite: true),
            engine: PreviewBotEngine(),
            store: PreviewBotProgressStore()
        )
    }
}
#endif
