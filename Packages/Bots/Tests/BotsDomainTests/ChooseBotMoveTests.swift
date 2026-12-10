//
//  ChooseBotMoveTests.swift
//  BotsDomainTests
//

import Testing
import ChessCore
@testable import BotsDomain

@Suite("Выбор хода бота")
struct ChooseBotMoveTests {

    /// Видит на 2 полухода, ошибается не случайно, ловушки и выбор — по сценарию
    private let style = BotStyle(sightDepth: 2, randomMoveChance: 0.1, trapChance: 0.3, choiceMargin: 50)

    /// После 1. e4 f6 2. Qh5+ у чёрных единственный ход g6
    private let onlyMovePosition: [UCIMove] = [.m("e2e4"), .m("f7f6"), .m("d1h5")]

    @Test("Единственный ход играется сразу, без движка и бросков")
    func onlyMove() async {
        let engine = BotMoveSearchMock()
        let random = BotRandomSourceMock()

        let move = await ChooseBotMove(engine: engine, random: random)(after: onlyMovePosition, style: style)

        #expect(move == .m("g7g6"))
        #expect(engine.candidatesRequests.isEmpty)
        #expect(random.askedProbabilities.isEmpty)
    }

    @Test("Случайный ход — из допустимых, движок не спрашивается")
    func randomMove() async {
        let engine = BotMoveSearchMock()
        let legal = ChooseBotMove.legalMoves(after: [])
        let random = BotRandomSourceMock(chances: [true], indices: [5])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(legal.count == 20)
        #expect(move == legal[5])
        #expect(random.askedProbabilities == [0.1])
        #expect(engine.candidatesRequests.isEmpty)
    }

    @Test("Бот смотрит на свою глубину и выбирает среди почти равных ходов")
    func naturalChoice() async {
        let engine = BotMoveSearchMock()
        engine.seen = [.m("e2e4", 40), .m("d2d4", 0), .m("g1f3", -20)]
        // случайного хода нет, ловушки нет, из почти равных — второй
        let random = BotRandomSourceMock(chances: [false, false], indices: [1])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(move == .m("d2d4"))
        #expect(engine.candidatesRequests.first?.depth == 2)
        #expect(engine.candidatesRequests.first?.count == ChooseBotMove.candidateCount)
        // без броска на ловушку глубже не проверяется
        #expect(engine.scoreRequests.isEmpty)
    }

    @Test("Ход хуже лучшего больше чем на choiceMargin не выбирается")
    func outsideMarginIgnored() async {
        let engine = BotMoveSearchMock()
        engine.seen = [.m("e2e4", 40), .m("a2a3", -20)]
        let random = BotRandomSourceMock(chances: [false, false])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(move == .m("e2e4"))
    }

    @Test("Ловушка: заманчиво на глубине бота, проигрывает при проверке")
    func fallsIntoTrap() async {
        let engine = BotMoveSearchMock()
        // a2a3 кажется лучшим, но при проверке теряет фигуру
        engine.seen = [.m("a2a3", 60), .m("e2e4", 40), .m("h2h4", -200)]
        // оценки глазами соперника: минус — хорошо для бота
        engine.replies = ["a2a3": 280, "e2e4": -30, "h2h4": 200]
        let random = BotRandomSourceMock(chances: [false, true], indices: [0])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(move == .m("a2a3"))
        #expect(engine.scoreRequests.allSatisfy { $0.depth == style.verifyDepth })
        #expect(engine.scoreRequests.count == 3)
    }

    @Test("Плохой ход, который и на глубине бота выглядит плохо, — не ловушка")
    func obviousBlunderIsNotATrap() async {
        let engine = BotMoveSearchMock()
        engine.seen = [.m("e2e4", 40), .m("h2h4", -200)]
        engine.replies = ["e2e4": -30, "h2h4": 400]
        // ловушки нет — выбор среди почти равных, там один e2e4
        let random = BotRandomSourceMock(chances: [false, true])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(move == .m("e2e4"))
    }

    @Test("Неточность меньше trapLoss ловушкой не считается")
    func smallLossIsNotATrap() async {
        let engine = BotMoveSearchMock()
        engine.seen = [.m("e2e4", 40), .m("d2d4", 30)]
        engine.replies = ["e2e4": -40, "d2d4": 60]
        let random = BotRandomSourceMock(chances: [false, true], indices: [0])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(move == .m("e2e4"))
    }

    @Test("Ход, после которого проверке нечего считать, не ловушка")
    func unverifiedMoveSkipped() async {
        let engine = BotMoveSearchMock()
        engine.seen = [.m("e2e4", 40), .m("d2d4", 30)]
        engine.replies = ["e2e4": -40]
        let random = BotRandomSourceMock(chances: [false, true], indices: [1])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        // ловушки нет, выбор среди почти равных — второй
        #expect(move == .m("d2d4"))
    }

    @Test("Список ходов не пришёл — ход обычным поиском")
    func fallsBackToPlainSearch() async {
        let engine = BotMoveSearchMock()
        engine.bestMoveAnswer = .m("g1f3")
        let random = BotRandomSourceMock(chances: [false])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(move == .m("g1f3"))
        #expect(engine.bestMoveRequests == 1)
    }

    @Test("Движок молчит совсем — случайный допустимый ход, партия не встаёт")
    func engineSilentStillMoves() async {
        let engine = BotMoveSearchMock()
        let legal = ChooseBotMove.legalMoves(after: [])
        let random = BotRandomSourceMock(chances: [false], indices: [3])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(move == legal[3])
    }

    @Test("Недопустимые ходы движка отбрасываются")
    func illegalEngineMovesDropped() async {
        let engine = BotMoveSearchMock()
        // e2e5 в начальной позиции невозможен
        engine.seen = [.m("e2e5", 90), .m("d2d4", 30)]
        let random = BotRandomSourceMock(chances: [false, false])

        let move = await ChooseBotMove(engine: engine, random: random)(after: [], style: style)

        #expect(move == .m("d2d4"))
    }

    @Test("Нет допустимых ходов — хода нет")
    func noLegalMoves() async {
        // мат дурака: 1. f3 e5 2. g4 Qh4#
        let moves: [UCIMove] = [.m("f2f3"), .m("e7e5"), .m("g2g4"), .m("d8h4")]

        let move = await ChooseBotMove(engine: BotMoveSearchMock(), random: BotRandomSourceMock())(after: moves, style: style)

        #expect(move == nil)
    }

    @Test("Превращение пешки среди допустимых — в ферзя")
    func promotionIsQueen() {
        // белая пешка дошла до b7 через взятия, превращение на a8, b8 или c8
        let moves: [UCIMove] = [
            .m("a2a4"), .m("b7b5"), .m("a4b5"), .m("a7a6"), .m("b5a6"),
            .m("c8b7"), .m("a6b7"), .m("h7h6")
        ]
        let promotions = ChooseBotMove.legalMoves(after: moves).filter { $0.from == UCIMove.m("b7a8").from }

        #expect(!promotions.isEmpty)
        #expect(promotions.allSatisfy { $0.promotion == .queen })
    }
}
