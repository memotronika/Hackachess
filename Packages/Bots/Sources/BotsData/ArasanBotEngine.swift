//
//  ArasanBotEngine.swift
//  BotsData
//

import Foundation
import OSLog
import ChessCore
import Engine
import BotsDomain

private let logger = Logger(subsystem: "HackaChess", category: "Bots")

/// Движок для партии с ботом: Arasan в полную силу.
///
/// Слабость бота задаёт не движок, а `ChooseBotMove`: он просит у движка
/// ходы на мелкой глубине и проверку на глубокой и сам решает, какой ход
/// сыграть. Встроенное ослабление Arasan (`Strength`) не используется.
///
/// Пока экран партии открыт, движок заявлен в `EngineActivity`, и фоновый
/// анализ подписок ему уступает. Пока ход за игроком, движок одолжен
/// истории партий (`lend`): она считает в том числе эту партию. Любой
/// запрос бота забирает движок назад и заново выставляет его настройки —
/// анализ мог их сменить. Запускается при первой партии.
public actor ArasanBotEngine: BotEngine {

    private let engine: UCIEngine
    private let activity: EngineActivity

    private var activityToken: UUID?
    /// Движок одолжен анализу истории: перед поиском вернуть настройки бота
    private var isLent = false

    /// `activity` без значения по умолчанию: `EngineActivity.shared` живёт на
    /// главном акторе, и подставить его может только вызывающий оттуда код.
    public init(engine: UCIEngine = .shared, activity: EngineActivity) {
        self.engine = engine
        self.activity = activity
    }

    public func prepare() async throws {
        if activityToken == nil {
            activityToken = await activity.begin()
        } else if isLent {
            await activity.reclaim(activityToken)
        }
        isLent = false
        try await engine.start()

        // движок мог считать фоновый анализ партий — сначала дождаться остановки
        await engine.stopAnalysis()
        await engine.newGame()
        await applyBotSettings()
    }

    // MARK: - Поиск для выбора хода (BotMoveSearch)

    public func candidates(after moves: [UCIMove], depth: Int, count: Int) async -> [BotScoredMove] {
        await takeBack()
        guard let fen = Self.fen(after: moves) else {
            logger.error("candidates: ходы партии не проходят, \(moves.count, privacy: .public) полуходов")
            return []
        }

        // Поиск до глубины самим движком, без нашего `stop` посреди поиска:
        // подробности — в `UCIEngine.evaluate(fen:multiPV:depth:)`
        let update = await engine.evaluate(fen: fen, multiPV: count, depth: depth)

        guard let lines = update?.lines, !lines.isEmpty else {
            logger.error("candidates: движок не дал линий, depth \(depth, privacy: .public), fen \(fen, privacy: .public)")
            return []
        }
        return lines.compactMap { line in
            guard let text = line.move, let move = UCIMove(text) else { return nil }
            return BotScoredMove(move: move, score: Self.centipawns(line.score))
        }
    }

    public func score(after moves: [UCIMove], depth: Int) async -> Int? {
        await takeBack()
        guard let fen = Self.fen(after: moves) else { return nil }

        let update = await engine.evaluate(fen: fen, multiPV: 1, depth: depth)
        return update?.best.map { Self.centipawns($0.score) }
    }

    /// Запасной ход для выбора хода — то же, что подсказка
    public func bestMove(after moves: [UCIMove], thinkTime: Duration) async -> UCIMove? {
        await hint(after: moves, thinkTime: thinkTime)
    }

    // MARK: - Подсказка

    public func hint(after moves: [UCIMove], thinkTime: Duration) async -> UCIMove? {
        await takeBack()
        // после поиска кандидатов осталось несколько линий — здесь нужна одна
        await engine.send("setoption name MultiPV value 1")
        let best = await engine.bestMove(
            moves: moves.map(\.text),
            limits: .init(movetime: thinkTime)
        )
        return best.flatMap(UCIMove.init)
    }

    // MARK: - Занятость движка

    public func lend() async {
        guard let token = activityToken, !isLent else { return }
        isLent = true
        await activity.lend(token)
    }

    public func release() async {
        guard let token = activityToken else { return }
        activityToken = nil
        isLent = false
        await activity.end(token)
    }

    // MARK: - Внутреннее

    /// Забрать одолженный движок: анализ уступит (у него вырастет `epoch`),
    /// его поиск остановим сами. Настройки бота — заново.
    private func takeBack() async {
        guard isLent else { return }
        isLent = false
        await activity.reclaim(activityToken)
        await engine.stopAnalysis()
        await applyBotSettings()
    }

    /// Одна линия, стандартные потоки и полная сила: анализ мог сменить всё это
    private func applyBotSettings() async {
        await engine.send("setoption name MultiPV value 1")
        await engine.setThreads(UCIEngine.defaultThreads)
        await engine.setFullStrength()
        await engine.setStrength(level: 100)
    }

    /// Позиция после ходов партии от начальной расстановки.
    /// nil — ход в записи не проходит (запись испорчена).
    private static func fen(after moves: [UCIMove]) -> String? {
        let game = ChessGame()
        for move in moves {
            guard game.makeMove(from: move.from, to: move.to, promotion: move.promotion) else { return nil }
        }
        return game.fen
    }

    /// Оценка движка в сантипешках; мат — по правилу `BotScore`
    private static func centipawns(_ score: EngineScore) -> Int {
        switch score {
        case .centipawns(let value):
            return value
        case .mate(let moves) where moves > 0:
            return BotScore.mate - moves
        case .mate(let moves):
            // 0 — мат уже стоит стороне, чей ход
            return -(BotScore.mate + moves)
        }
    }
}
