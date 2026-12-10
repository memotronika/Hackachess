//
//  ChooseBotMove.swift
//  BotsDomain
//

import Foundation
import ChessCore

/// Выбор хода бота по его стилю (`BotStyle`).
///
/// Порядок решений:
/// 1. Единственный ход — играется сразу, движок не нужен.
/// 2. С вероятностью `randomMoveChance` — случайный допустимый ход.
/// 3. Движок показывает лучшие ходы на глубине бота (`sightDepth`) —
///    это то, что бот «видит».
/// 4. С вероятностью `trapChance` ищется ловушка: ход, заманчивый на
///    глубине бота, но проигрывающий при проверке глубже
///    (`verifyDepth`) хотя бы `trapLoss`. Нашлась — бот на неё попадается.
/// 5. Иначе — любой из ходов, которые на глубине бота почти не хуже
///    лучшего (`choiceMargin`).
///
/// Партия не должна вставать из-за движка: если на шаге 3 он ничего не
/// вернул, ход берётся обычным поиском в полную силу, а если и его нет —
/// случайный допустимый. Пока допустимые ходы есть, ход есть всегда.
/// Ходы движка сверяются с допустимыми и не прошедшие отбрасываются.
public struct ChooseBotMove: Sendable {

    /// Проигрыш хотя бы столько при проверке — уже ошибка, а не неточность
    public static let trapLoss = 150

    /// Сколько лучших ходов бот рассматривает
    public static let candidateCount = 8

    /// Время на запасной поиск, когда список ходов не пришёл
    public static let fallbackThinkTime = Duration.milliseconds(500)

    private let engine: BotMoveSearch
    private let random: BotRandomSource

    public init(engine: BotMoveSearch, random: BotRandomSource = SystemBotRandomSource()) {
        self.engine = engine
        self.random = random
    }

    /// Ход бота после `moves` (партия от начальной позиции).
    /// nil — только если допустимых ходов нет.
    public func callAsFunction(after moves: [UCIMove], style: BotStyle) async -> UCIMove? {
        let legal = Self.legalMoves(after: moves)
        guard !legal.isEmpty else { return nil }
        if legal.count == 1 { return legal[0] }

        if random.chance(style.randomMoveChance) {
            return legal[random.index(below: legal.count)]
        }

        let seen = await engine.candidates(
            after: moves,
            depth: style.sightDepth,
            count: Self.candidateCount
        ).filter { Self.isLegal($0.move, in: legal) }
        guard let best = seen.first else {
            return await fallback(after: moves, legal: legal)
        }

        if random.chance(style.trapChance),
           let trap = await trap(among: seen, after: moves, style: style) {
            return trap
        }

        let natural = seen.filter { best.score - $0.score <= style.choiceMargin }
        return natural[random.index(below: natural.count)].move
    }

    // MARK: - Ловушка

    /// Проверяет каждый увиденный ход глубже. Ловушка — ход, заманчивый
    /// для бота, который при проверке хуже лучшего найденного хотя бы на
    /// `trapLoss`. Ходы, после которых партия кончается, не проверяются:
    /// мат или пат бот на своей глубине уже видит верно.
    private func trap(among seen: [BotScoredMove], after moves: [UCIMove], style: BotStyle) async -> UCIMove? {
        guard let bestSeen = seen.first?.score else { return nil }

        var truth: [UCIMove: Int] = [:]
        for candidate in seen {
            // оценка после хода — глазами соперника, поэтому со знаком минус
            if let reply = await engine.score(after: moves + [candidate.move], depth: style.verifyDepth) {
                truth[candidate.move] = -reply
            }
        }
        guard let trueBest = truth.values.max() else { return nil }

        let traps = seen.filter { candidate in
            guard let real = truth[candidate.move] else { return false }
            let looksGood = bestSeen - candidate.score <= style.temptationMargin
            let losesForReal = trueBest - real >= Self.trapLoss
            return looksGood && losesForReal
        }
        guard !traps.isEmpty else { return nil }
        return traps[random.index(below: traps.count)].move
    }

    // MARK: - Запасной путь

    /// Список ходов не пришёл: обычный поиск, а без него — случайный ход
    private func fallback(after moves: [UCIMove], legal: [UCIMove]) async -> UCIMove {
        if let move = await engine.bestMove(after: moves, thinkTime: Self.fallbackThinkTime),
           Self.isLegal(move, in: legal) {
            return move
        }
        return legal[random.index(below: legal.count)]
    }

    // MARK: - Допустимые ходы

    /// Ход движка допустим, если совпадает с допустимым по полям «откуда»
    /// и «куда». Фигура превращения не сравнивается: в списке допустимых
    /// только ферзь, а движок может выбрать и другую.
    static func isLegal(_ move: UCIMove, in legal: [UCIMove]) -> Bool {
        legal.contains { $0.from == move.from && $0.to == move.to }
    }

    /// Все допустимые ходы после `moves`, в устойчивом порядке.
    /// Превращение пешки — только в ферзя: случайному ходу этого хватает.
    static func legalMoves(after moves: [UCIMove]) -> [UCIMove] {
        let game = ChessGame()
        for move in moves {
            guard game.makeMove(from: move.from, to: move.to, promotion: move.promotion) else { break }
        }

        var result: [UCIMove] = []
        for (from, targets) in game.allLegalMoves {
            let isPawn = game.position.board[from]?.type == .pawn
            for to in targets {
                let promotes = isPawn && (to.row == 0 || to.row == 7)
                result.append(UCIMove(from: from, to: to, promotion: promotes ? .queen : nil))
            }
        }
        return result.sorted { $0.text < $1.text }
    }
}
