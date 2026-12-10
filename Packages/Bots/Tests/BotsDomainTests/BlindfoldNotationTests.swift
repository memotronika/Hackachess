//
//  BlindfoldNotationTests.swift
//  BotsDomainTests
//

import Testing
import ChessCore
@testable import BotsDomain

@Suite("Ход вслепую: разбор записи")
struct BlindfoldNotationTests {

    private func parse(_ text: String, fen: String? = nil) throws -> Result<UCIMove, BlindfoldMoveError> {
        let game = try fen.map(ChessGame.init(fen:)) ?? ChessGame()
        return BlindfoldNotation.move(from: text, in: game)
    }

    private func uci(_ text: String) -> UCIMove? { UCIMove(text) }

    // MARK: - Обычные ходы

    @Test("Ход пешкой и фигурой из начальной позиции")
    func plainMoves() throws {
        #expect(try parse("e4") == .success(uci("e2e4")!))
        #expect(try parse("Nf3") == .success(uci("g1f3")!))
    }

    @Test("Строчная буква фигуры, которая не совпадает с вертикалью, понимается как фигура")
    func lowercasePiece() throws {
        #expect(try parse("nf3") == .success(uci("g1f3")!))
    }

    @Test("Пробелы по краям и внутри не мешают")
    func whitespace() throws {
        #expect(try parse("  N f3 ") == .success(uci("g1f3")!))
    }

    @Test("Значки шаха, мата, взятия и оценки разрешены, но не обязательны")
    func decorations() throws {
        #expect(try parse("e4+") == .success(uci("e2e4")!))
        #expect(try parse("Nf3#") == .success(uci("g1f3")!))
        #expect(try parse("Nf3!?") == .success(uci("g1f3")!))
        #expect(try parse("Nxf3") == .success(uci("g1f3")!))
    }

    @Test("Длинная запись с клеткой откуда тоже принимается")
    func longNotation() throws {
        #expect(try parse("e2e4") == .success(uci("e2e4")!))
        #expect(try parse("e2-e4") == .success(uci("e2e4")!))
        #expect(try parse("Ng1-f3") == .success(uci("g1f3")!))
    }

    // MARK: - Рокировка

    private let castlingFEN = "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"

    @Test("Рокировка буквой O и нулём, в любом регистре, с шахом")
    func castling() throws {
        for text in ["O-O", "0-0", "o-o", "OO", "O-O+"] {
            #expect(try parse(text, fen: castlingFEN) == .success(uci("e1g1")!), "\(text)")
        }
        for text in ["O-O-O", "0-0-0", "ooo"] {
            #expect(try parse(text, fen: castlingFEN) == .success(uci("e1c1")!), "\(text)")
        }
    }

    @Test("Рокировка без права — нелегальна")
    func castlingWithoutRights() throws {
        #expect(try parse("O-O") == .failure(.illegal))
    }

    // MARK: - Превращение

    private let promotionFEN = "8/4P3/8/8/8/8/8/k6K w - - 0 1"

    @Test("Превращение со знаком = и без, буква фигуры в любом регистре")
    func promotion() throws {
        #expect(try parse("e8=Q", fen: promotionFEN) == .success(uci("e7e8q")!))
        #expect(try parse("e8Q", fen: promotionFEN) == .success(uci("e7e8q")!))
        #expect(try parse("e8=n", fen: promotionFEN) == .success(uci("e7e8n")!))
        #expect(try parse("e8=Q+", fen: promotionFEN) == .success(uci("e7e8q")!))
    }

    @Test("Превращение без фигуры — просим указать фигуру")
    func promotionWithoutPiece() throws {
        #expect(try parse("e8", fen: promotionFEN) == .failure(.promotionPieceRequired))
    }

    @Test("Фигура превращения у хода, который не превращение, — нелегально")
    func promotionPieceOnOrdinaryMove() throws {
        #expect(try parse("e4=Q") == .failure(.illegal))
    }

    // MARK: - Уточнение

    private let twoKnightsFEN = "4k3/8/8/8/8/8/8/1N2KN2 w - - 0 1"
    private let twoRooksFEN = "4k3/8/8/8/8/R7/8/R3K3 w - - 0 1"

    @Test("Ход, который могут сделать две фигуры, — неоднозначен")
    func ambiguous() throws {
        #expect(try parse("Nd2", fen: twoKnightsFEN) == .failure(.ambiguous))
        #expect(try parse("Ra2", fen: twoRooksFEN) == .failure(.ambiguous))
    }

    @Test("Вертикаль или горизонталь снимает неоднозначность")
    func disambiguated() throws {
        #expect(try parse("Nbd2", fen: twoKnightsFEN) == .success(uci("b1d2")!))
        #expect(try parse("Nfd2", fen: twoKnightsFEN) == .success(uci("f1d2")!))
        #expect(try parse("R1a2", fen: twoRooksFEN) == .success(uci("a1a2")!))
        #expect(try parse("R3a2", fen: twoRooksFEN) == .success(uci("a3a2")!))
    }

    // MARK: - Пешки

    private let pawnCaptureFEN = "4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1"

    @Test("Взятие пешкой — с x и без")
    func pawnCapture() throws {
        #expect(try parse("exd5", fen: pawnCaptureFEN) == .success(uci("e4d5")!))
        #expect(try parse("ed5", fen: pawnCaptureFEN) == .success(uci("e4d5")!))
    }

    @Test("Ход пешкой без вертикали — только продвижение, не взятие")
    func pawnPushIsNotCapture() throws {
        #expect(try parse("d5", fen: pawnCaptureFEN) == .failure(.illegal))
    }

    @Test("Взятие на проходе")
    func enPassant() throws {
        let fen = "4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1"
        #expect(try parse("exd6", fen: fen) == .success(uci("e5d6")!))
    }

    @Test("Строчная b — вертикаль пешки, а не слон")
    func lowercaseBIsFile() throws {
        let fen = "4k3/8/8/8/8/2p5/1P1B4/4K3 w - - 0 1"
        #expect(try parse("bxc3", fen: fen) == .success(uci("b2c3")!))
        #expect(try parse("Bxc3", fen: fen) == .success(uci("d2c3")!))
    }

    // MARK: - Ошибки

    @Test("Невозможный в позиции ход — нелегален")
    func illegal() throws {
        #expect(try parse("e5") == .failure(.illegal))
        #expect(try parse("Qh5") == .failure(.illegal))
    }

    @Test("Ход королём на две клетки не считается рокировкой")
    func kingTwoSquaresIsNotCastling() throws {
        #expect(try parse("Kg1", fen: castlingFEN) == .failure(.illegal))
    }

    @Test("Не запись хода — не распознано")
    func unrecognized() throws {
        for text in ["hello", "N", "e9", "z4", "Ne8Q", "e"] {
            #expect(try parse(text) == .failure(.unrecognized), "\(text)")
        }
    }

    @Test("Пустая строка")
    func empty() throws {
        #expect(try parse("") == .failure(.empty))
        #expect(try parse("   ") == .failure(.empty))
    }
}

@Suite("Хранилище партий вслепую")
struct BlindfoldBotStoreTests {

    @Test("Уровни и звёзды — из обычного прогресса")
    func progressFromBase() async {
        let base = InMemoryBotProgressStoreMock()
        await base.record(botID: "b1", stars: 3)
        let store = BlindfoldBotStore(base: base, games: InMemoryBotProgressStoreMock())

        #expect(await store.progress().stars(for: "b1") == 3)
    }

    @Test("Победа вслепую звёзд не даёт")
    func recordIgnored() async {
        let base = InMemoryBotProgressStoreMock()
        let store = BlindfoldBotStore(base: base, games: InMemoryBotProgressStoreMock())

        await store.record(botID: "b1", stars: 5)

        #expect(await base.progress().stars(for: "b1") == 0)
    }

    @Test("Отложенная партия вслепую не трогает обычную")
    func separateActiveGame() async {
        let base = InMemoryBotProgressStoreMock()
        let games = InMemoryBotProgressStoreMock()
        let bot = BotCatalogue.all[0]
        let ordinary = BotGameSnapshot.new(bot: bot, userIsWhite: true)
        await base.setActiveGame(ordinary)
        let store = BlindfoldBotStore(base: base, games: games)

        let blindfold = BotGameSnapshot.new(bot: bot, userIsWhite: false)
        await store.setActiveGame(blindfold)

        #expect(await store.activeGame() == blindfold)
        #expect(await base.activeGame() == ordinary)

        await store.setActiveGame(nil)
        #expect(await store.activeGame() == nil)
        #expect(await base.activeGame() == ordinary)
    }
}

@Suite("Ход вслепую: может ли набранное стать ходом")
struct BlindfoldNotationPrefixTests {

    private func possible(_ text: String) -> Bool {
        BlindfoldNotation.isPossiblePrefix(text)
    }

    @Test("Пустая строка — начало любого хода")
    func empty() {
        #expect(possible(""))
    }

    @Test("Начало: фигура, вертикаль или рокировка — можно; значки — нельзя")
    func firstCharacter() {
        for text in ["K", "Q", "R", "B", "N", "e", "O-O", "O-O-O", "0-0"] {
            #expect(possible(text), "\(text)")
        }
        for text in ["x", "+", "#", "=", "4"] {
            #expect(!possible(text), "\(text)")
        }
    }

    @Test("Полные ходы и их начала")
    func completeMoves() {
        for text in ["Nf3", "Nbd2", "R1a2", "Qh4xe1", "Nxf3+", "Bb5#", "e4", "exd5", "e8=Q", "e8Q", "exd8=N#", "O-O+", "O-O-O#", "e2e4", "Ng1-f3"] {
            #expect(possible(text), "\(text)")
            for end in text.indices {
                #expect(possible(String(text[..<end])), "начало «\(text[..<end])» хода \(text)")
            }
        }
    }

    @Test("Фигура не идёт после фигуры, взятие — дважды, шах — до клетки")
    func pieceSequences() {
        for text in ["NK", "Nxx", "N+", "Nx+", "Nf3+#", "Nf3=Q", "Nf3Q"] {
            #expect(!possible(text), "\(text)")
        }
    }

    @Test("Превращение — только на первой или последней горизонтали")
    func promotionRank() {
        #expect(possible("e8="))
        #expect(possible("e1=Q"))
        #expect(!possible("e4="))
        #expect(!possible("e4Q"))
        #expect(!possible("e8+"), "пешка на последней горизонтали обязана превратиться")
    }

    @Test("Пешка бьёт только на соседнюю вертикаль")
    func pawnCaptureAdjacent() {
        #expect(possible("exd"))
        #expect(possible("exf"))
        #expect(!possible("exh"))
        #expect(!possible("exe"))
    }

    @Test("После рокировки — только шах или мат")
    func afterCastling() {
        #expect(possible("O-O"))
        #expect(possible("O-O-"))
        #expect(possible("O-O#"))
        #expect(!possible("O-OK"))
        #expect(!possible("O-O-O-O"))
        #expect(!possible("O-OO-O"))
        #expect(!possible("eO-O"))
    }
}
