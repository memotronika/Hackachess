//
//  BotMoveSearch.swift
//  BotsDomain
//

import Foundation
import ChessCore

/// Ход и его оценка глазами движка.
public struct BotScoredMove: Hashable, Sendable {
    public let move: UCIMove
    /// Сантипешки с точки зрения стороны, чей ход. Мат — см. `BotScore`.
    public let score: Int

    public init(move: UCIMove, score: Int) {
        self.move = move
        self.score = score
    }
}

/// Оценки в сантипешках. Мат переводится в число, чтобы его можно было
/// сравнивать с обычными оценками: мат в N ходов — `mate - N`,
/// получить мат в N ходов — `-(mate - N)`.
public enum BotScore {
    public static let mate = 10_000
}

/// Что выбору хода бота (`ChooseBotMove`) нужно от движка.
/// Движок считает в полную силу: ослабляет бота сам выбор хода.
public protocol BotMoveSearch: Sendable {

    /// Лучшие `count` ходов позиции после `moves` при поиске на глубину
    /// `depth`, лучший первым. Оценки — с точки зрения стороны, чей ход.
    /// Пусто — движок не ответил.
    func candidates(after moves: [UCIMove], depth: Int, count: Int) async -> [BotScoredMove]

    /// Оценка позиции после `moves` при поиске на глубину `depth`,
    /// с точки зрения стороны, чей ход. nil — позиция кончилась (мат, пат)
    /// или движок не ответил.
    func score(after moves: [UCIMove], depth: Int) async -> Int?

    /// Лучший ход в полную силу за `thinkTime` — запасной путь,
    /// когда `candidates` ничего не вернул.
    func bestMove(after moves: [UCIMove], thinkTime: Duration) async -> UCIMove?
}
