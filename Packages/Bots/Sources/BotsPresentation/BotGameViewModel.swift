//
//  BotGameViewModel.swift
//  BotsPresentation
//

import Foundation
import Observation
import ChessCore
import ChessUI
import BotsDomain

/// Партия с ботом: ходы пользователя, ответы движка, подсказка, возврат хода,
/// сдача и сохранение отложенной партии после каждого хода.
@MainActor
@Observable
public final class BotGameViewModel: BoardDataSourceProtocol {

    /// Почему партия не может продолжаться. Текст для экрана — в `L10n`.
    public enum Failure: Equatable, Sendable {
        case engineDidNotStart
        case engineGaveNoMove
    }

    public enum State: Equatable {
        /// Поднимаем движок и восстанавливаем позицию
        case preparing
        case userTurn
        case botThinking
        case finished(BotGameOutcome)
        case failed(Failure)
    }

    // MARK: - Состояние

    public private(set) var state: State = .preparing
    public private(set) var snapshot: BotGameSnapshot

    public let bot: Bot
    public let presenter = BoardPresenter()

    public var userColor: PieceColor { snapshot.userIsWhite ? .white : .black }

    /// Ходы партии в записи SAN — для списка ходов на экране
    public var moveList: [String] { game.sanHistory }

    /// Включено рисование стрелок: палец по доске чертит, а не ходит
    public var isDrawingArrows: Bool { presenter.drawMode }

    /// Рисовать можно, пока партия идёт, — и во время хода бота тоже
    public var canDrawArrows: Bool { state == .userTurn || state == .botThinking }

    // MARK: - Зависимости

    private var game = ChessGame()
    private let engine: BotEngine
    private let store: BotProgressStore
    private let recorder: BotGameRecorder
    private let finishGame: FinishBotGame
    private let chooseMove: ChooseBotMove

    /// Подсказка считается в полную силу, иначе она бесполезна
    private let hintThinkTime = Duration.milliseconds(600)

    /// Растёт при каждом входе в партию. Отложенные ответы движка сверяются
    /// с ним и не трогают доску, если экран уже ушёл или партия перезапущена.
    private var session = 0

    public init(
        bot: Bot,
        snapshot: BotGameSnapshot,
        engine: BotEngine,
        store: BotProgressStore,
        recorder: BotGameRecorder = NoBotGameRecorder(),
        random: BotRandomSource = SystemBotRandomSource()
    ) {
        self.bot = bot
        self.snapshot = snapshot
        self.engine = engine
        self.store = store
        self.recorder = recorder
        self.finishGame = FinishBotGame(store: store, recorder: recorder)
        self.chooseMove = ChooseBotMove(engine: engine, random: random)

        presenter.dataSource = self
        presenter.isFlipped = !snapshot.userIsWhite
    }

    // MARK: - BoardDataSourceProtocol

    public var position: Position { game.position }
    public var canInteract: Bool { state == .userTurn }

    public func legalTargets(from square: Square) -> Set<Square> {
        game.allLegalMoves[square] ?? []
    }

    public func handleMoveIntent(from: Square, to: Square, promotion: PieceType?) {
        guard state == .userTurn else { return }
        guard game.makeMove(from: from, to: to, promotion: promotion),
              let applied = game.moveHistory.last else { return }

        // стрелки были планом на этот ход — после него они только мешают
        presenter.clearAnnotations()
        presenter.didApplyMove(applied)
        snapshot.moves.append(UCIMove(move: applied).text)

        state = .botThinking
        let current = session
        Task {
            // в историю — до ответа бота: записи идут строго по порядку ходов
            await self.recordChange()
            await self.advance(session: current)
        }
    }

    /// Ход, набранный записью (партия вслепую). Возвращает ошибку, если ход
    /// не принят; не в свой ход ничего не делает.
    public func play(notation: String) -> BlindfoldMoveError? {
        guard state == .userTurn else { return nil }
        switch BlindfoldNotation.move(from: notation, in: game) {
        case .success(let move):
            handleMoveIntent(from: move.from, to: move.to, promotion: move.promotion)
            return nil
        case .failure(let error):
            return error
        }
    }

    // MARK: - Жизненный цикл партии

    /// Вход в партию (`.task` экрана). Отмена задачи — экран закрыт.
    public func start() async {
        session += 1
        let current = session
        state = .preparing

        // Позиция ставится первой: доске незачем ждать движок, а если он
        // не поднимется — пусть пустым будет экран ошибки, а не доска.
        restorePosition()

        do {
            try await engine.prepare()
        } catch {
            state = .failed(.engineDidNotStart)
            return
        }

        // Экран успел закрыться, пока поднимался движок: отдаём его обратно,
        // иначе фоновый анализ партий будет ждать вечно.
        guard !Task.isCancelled, current == session else {
            await engine.release()
            return
        }

        // Прежняя отложенная партия (другой бот или сторона) стирается этой:
        // в истории она остаётся недоигранной
        if let previous = await store.activeGame(), previous.id != snapshot.id {
            await recorder.gameAbandoned(previous)
        }
        await store.setActiveGame(snapshot)
        await advance(session: current)
    }

    /// Экран партии закрылся — движок свободен для фонового анализа.
    /// Начатый поиск хода дойдёт до конца, но доску уже не тронет.
    public func stop() {
        session += 1
        Task { await engine.release() }
    }

    /// Проигрывать ходы заново нельзя — получится очередь звуков и анимаций.
    /// Поэтому позиция собирается молча, а доске сообщается результат.
    private func restorePosition() {
        game = ChessGame()
        for move in snapshot.uciMoves {
            guard game.makeMove(from: move.from, to: move.to, promotion: move.promotion) else { break }
        }
        presenter.resetBoard(lastMove: game.moveHistory.last)
    }

    /// Решает, чей сейчас ход, и доигрывает за бота.
    private func advance(session current: Int) async {
        guard current == session else { return }

        if let outcome = BotGameOutcome.evaluate(game, userColor: userColor, snapshot: snapshot) {
            await finish(outcome)
            return
        }

        guard game.position.sideToMove != userColor else {
            state = .userTurn
            // пока игрок думает, движок считает историю партий
            await engine.lend()
            return
        }

        state = .botThinking
        await playBotMove(session: current)
    }

    private func playBotMove(session current: Int) async {
        let started = ContinuousClock.now
        let answer = await chooseMove(after: snapshot.uciMoves, style: bot.style)
        // ход часто находится мгновенно — мгновенный ответ выглядит неживым
        await pause(atLeast: bot.thinkTime, since: started)
        guard current == session else { return }

        // Позиция не терминальная (это проверил advance), значит ход обязан
        // быть. Без него — ошибка, а не повторный запрос: иначе получился бы
        // бесконечный цикл опросов движка.
        guard let answer,
              game.makeMove(from: answer.from, to: answer.to, promotion: answer.promotion),
              let applied = game.moveHistory.last else {
            state = .failed(.engineGaveNoMove)
            return
        }

        presenter.didApplyMove(applied)
        snapshot.moves.append(answer.text)
        await recordChange()
        await store.setActiveGame(snapshot)
        await advance(session: current)
    }

    /// Дождаться, чтобы с `start` прошло не меньше `duration`
    private func pause(atLeast duration: Duration, since start: ContinuousClock.Instant) async {
        let remaining = duration - (ContinuousClock.now - start)
        guard remaining > .zero else { return }
        do {
            try await Task.sleep(for: remaining)
        } catch {
            // задачу отменили — экран закрыт, ждать незачем; ход отсеет проверка сессии
        }
    }

    // MARK: - Исход

    private func finish(_ outcome: BotGameOutcome) async {
        state = .finished(outcome)
        if presenter.drawMode { presenter.toggleDrawMode() }
        await finishGame(outcome, bot: bot, snapshot: snapshot)
        // партия кончилась — движок свободен: история досчитывает её отчёт
        await engine.lend()
    }

    public func resign() async {
        if case .finished = state { return }
        await finish(.botWon)
    }

    // MARK: - Стрелки

    /// Повторная стрелка по тем же клеткам стирает её, касание одной клетки
    /// подсвечивает её. Нарисованное остаётся и после выключения режима.
    public func toggleArrows() {
        guard canDrawArrows || presenter.drawMode else { return }
        presenter.toggleDrawMode()
    }

    // MARK: - Подсказка и возврат хода

    /// Стрелка лучшего хода. Стоит звезды — и снимается сама,
    /// когда ход сыгран.
    public func takeHint() async {
        guard state == .userTurn else { return }
        let current = session

        snapshot.hintsUsed += 1
        await store.setActiveGame(snapshot)

        let best = await engine.hint(after: snapshot.uciMoves, thinkTime: hintThinkTime)
        guard current == session, state == .userTurn else { return }
        // подсказка забрала движок — снова отдать, игрок всё ещё думает
        await engine.lend()
        guard let best else { return }
        presenter.addArrow(from: best.from, to: best.to)
    }

    /// Откатывает ход целиком — свой и ответ бота.
    public func takeBack() async {
        guard state == .userTurn, snapshot.moves.count >= 2 else { return }

        snapshot.takebacksUsed += 1
        snapshot.moves.removeLast(2)

        _ = game.undo()
        _ = game.undo()
        presenter.clearAnnotations()
        presenter.resetBoard(lastMove: game.moveHistory.last)
        await recordChange()

        await store.setActiveGame(snapshot)
    }

    // MARK: - История

    /// Каждый ход — в историю: там по нему сразу запускается анализ.
    /// Пустую партию история не пишет сама.
    private func recordChange() async {
        await recorder.gameChanged(snapshot, bot: bot)
    }
}

private extension UCIMove {
    init(move: Move) {
        var promotion: PieceType?
        if case .promotion(let type) = move.flag { promotion = type }
        self.init(from: move.from, to: move.to, promotion: promotion)
    }
}
