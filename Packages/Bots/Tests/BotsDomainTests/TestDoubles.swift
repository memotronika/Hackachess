//
//  TestDoubles.swift
//  BotsDomainTests
//

import Foundation
import ChessCore
@testable import BotsDomain

/// Случайность по сценарию: броски и индексы отдаются по очереди.
/// Кончились — «нет» и нулевой индекс.
final class BotRandomSourceMock: BotRandomSource, @unchecked Sendable {
    var chances: [Bool]
    var indices: [Int]
    private(set) var askedProbabilities: [Double] = []

    init(chances: [Bool] = [], indices: [Int] = []) {
        self.chances = chances
        self.indices = indices
    }

    func chance(_ probability: Double) -> Bool {
        askedProbabilities.append(probability)
        return chances.isEmpty ? false : chances.removeFirst()
    }

    func index(below count: Int) -> Int {
        let value = indices.isEmpty ? 0 : indices.removeFirst()
        precondition(value < count, "индекс \(value) вне 0..<\(count)")
        return value
    }
}

/// Поиск с заранее заданными ответами. Тесты идут последовательно,
/// поэтому без синхронизации.
final class BotMoveSearchMock: BotMoveSearch, @unchecked Sendable {
    /// Ответ `candidates`
    var seen: [BotScoredMove] = []
    /// Ответ `score` по последнему ходу в `moves`
    var replies: [String: Int] = [:]
    /// Ответ `bestMove`
    var bestMoveAnswer: UCIMove?

    private(set) var candidatesRequests: [(depth: Int, count: Int)] = []
    private(set) var scoreRequests: [(lastMove: String, depth: Int)] = []
    private(set) var bestMoveRequests = 0

    func candidates(after moves: [UCIMove], depth: Int, count: Int) async -> [BotScoredMove] {
        candidatesRequests.append((depth, count))
        return seen
    }

    func score(after moves: [UCIMove], depth: Int) async -> Int? {
        let last = moves.last?.text ?? ""
        scoreRequests.append((last, depth))
        return replies[last]
    }

    func bestMove(after moves: [UCIMove], thinkTime: Duration) async -> UCIMove? {
        bestMoveRequests += 1
        return bestMoveAnswer
    }
}

extension UCIMove {
    /// Ход из записи для тестов; запись в тестах всегда правильная
    static func m(_ text: String) -> UCIMove {
        guard let move = UCIMove(text) else { fatalError("неверная запись хода \(text)") }
        return move
    }
}

extension BotScoredMove {
    static func m(_ text: String, _ score: Int) -> BotScoredMove {
        BotScoredMove(move: .m(text), score: score)
    }
}

/// Хранилище прогресса в памяти
actor InMemoryBotProgressStoreMock: BotProgressStore {
    private var stored = BotProgress()
    private var active: BotGameSnapshot?

    func progress() async -> BotProgress { stored }
    func record(botID: String, stars: Int) async { stored.record(botID: botID, stars: stars) }
    func activeGame() async -> BotGameSnapshot? { active }
    func setActiveGame(_ snapshot: BotGameSnapshot?) async { active = snapshot }
}
