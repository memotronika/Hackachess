//
//  RulesTests.swift
//  ChessCoreTests
//
//  Правила, на которых держится всё остальное: перебор ходов (perft),
//  права рокировки и ничьи.
//

import XCTest
@testable import ChessCore

private func sq(_ name: String) -> Square {
    Square.from(algebraic: name)!
}

/// Число ходов на глубину `depth` — эталон шахматных движков.
/// На последнем уровне ходы не делаются, а считаются: SAN с проверкой
/// мата на каждый ход слишком дорог для сотен тысяч листьев.
private func perft(_ game: ChessGame, depth: Int) -> Int {
    var nodes = 0
    for (from, targets) in game.allLegalMoves {
        for to in targets {
            let isPawn = game.position.board[from]?.type == .pawn
            let promotes = isPawn && (to.row == 0 || to.row == 7)
            let promotions: [PieceType?] = promotes ? [.queen, .rook, .bishop, .knight] : [nil]

            if depth == 1 {
                nodes += promotions.count
                continue
            }
            for promotion in promotions {
                guard game.makeMove(from: from, to: to, promotion: promotion) else {
                    XCTFail("ход \(from.algebraic)\(to.algebraic) из списка легальных не сделался")
                    continue
                }
                nodes += perft(game, depth: depth - 1)
                game.undo()
            }
        }
    }
    return nodes
}

final class PerftTests: XCTestCase {

    private func check(_ fen: String, _ expected: [Int], file: StaticString = #filePath, line: UInt = #line) throws {
        for (index, count) in expected.enumerated() {
            let game = try ChessGame(fen: fen)
            XCTAssertEqual(perft(game, depth: index + 1), count, "глубина \(index + 1)", file: file, line: line)
        }
    }

    func testStartingPosition() throws {
        try check(FEN.startingPosition, [20, 400, 8902])
    }

    /// «Kiwipete»: рокировки, взятия на проходе, превращения, связки
    func testKiwipete() throws {
        try check("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", [48, 2039, 97862])
    }

    /// Эндшпиль с взятием на проходе на шахе и связками
    func testPosition3() throws {
        try check("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", [14, 191, 2812, 43238])
    }

    func testPosition4() throws {
        try check("r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", [6, 264, 9467])
    }

    /// Превращения со взятием и шахом
    func testPosition5() throws {
        try check("rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", [44, 1486, 62379])
    }
}

final class CastlingRightsTests: XCTestCase {

    /// Две ладьи на a-вертикали: ход чужой (не домашней) не снимает право
    func testNonHomeRookMoveKeepsRight() throws {
        let game = try ChessGame(fen: "4k3/8/8/R7/8/8/8/R3K3 w Q - 0 1")
        XCTAssertTrue(game.makeMove(from: sq("a5"), to: sq("a6")))
        XCTAssertEqual(game.position.castlingRights.whiteQueensideRookFile, 0)
    }

    func testHomeRookMoveRevokesRight() throws {
        let game = try ChessGame(fen: "4k3/8/8/8/8/8/8/R3K3 w Q - 0 1")
        XCTAssertTrue(game.makeMove(from: sq("a1"), to: sq("a2")))
        XCTAssertNil(game.position.castlingRights.whiteQueensideRookFile)
    }

    /// Взятие ладьи соперника не на домашней горизонтали права не меняет
    func testCapturingNonHomeRookKeepsOpponentRight() throws {
        let game = try ChessGame(fen: "r3k3/8/8/8/r7/8/8/R3K3 w Qq - 0 1")
        XCTAssertTrue(game.makeMove(from: sq("a1"), to: sq("a4")))
        XCTAssertEqual(game.position.castlingRights.blackQueensideRookFile, 0)
    }

    func testCapturingHomeRookRevokesOpponentRight() throws {
        let game = try ChessGame(fen: "r3k3/8/8/8/8/8/8/R3K3 w Qq - 0 1")
        XCTAssertTrue(game.makeMove(from: sq("a1"), to: sq("a8")))
        XCTAssertNil(game.position.castlingRights.blackQueensideRookFile)
    }

    func testKingMoveRevokesBoth() throws {
        let game = try ChessGame(fen: "4k3/8/8/8/8/8/8/R3K2R w KQ - 0 1")
        XCTAssertTrue(game.makeMove(from: sq("e1"), to: sq("e2")))
        XCTAssertNil(game.position.castlingRights.whiteKingsideRookFile)
        XCTAssertNil(game.position.castlingRights.whiteQueensideRookFile)
    }
}

final class DrawTests: XCTestCase {

    func testInsufficientMaterial() throws {
        let dead = [
            "4k3/8/8/8/8/8/8/4K3 w - - 0 1",          // короли
            "4k3/8/8/8/8/8/8/3NK3 w - - 0 1",         // король и конь
            "4k3/8/8/8/8/8/8/2B1K3 w - - 0 1",        // король и слон
            "4kb2/8/8/8/8/8/8/2B1K3 w - - 0 1",       // слоны на полях одного цвета
        ]
        for fen in dead {
            XCTAssertTrue(try ChessGame(fen: fen).isInsufficientMaterial, fen)
        }

        let alive = [
            "2b1k3/8/8/8/8/8/8/2B1K3 w - - 0 1",      // слоны разных цветов
            "4k3/8/8/8/8/8/8/R3K3 w - - 0 1",         // ладья
            "4k3/8/8/8/8/8/P7/4K3 w - - 0 1",         // пешка
            "4k3/8/8/8/8/8/8/2NNK3 w - - 0 1",        // два коня: мат возможен
        ]
        for fen in alive {
            XCTAssertFalse(try ChessGame(fen: fen).isInsufficientMaterial, fen)
        }
    }

    func testFiftyMoveRule() throws {
        let game = try ChessGame(fen: "4k3/8/8/8/8/8/8/R3K3 w - - 99 80")
        XCTAssertNil(game.drawReason)
        XCTAssertTrue(game.makeMove(from: sq("a1"), to: sq("a2")))
        XCTAssertEqual(game.position.halfmoveClock, 100)
        XCTAssertEqual(game.drawReason, .fiftyMoveRule)
    }

    func testPawnMoveResetsClock() throws {
        let game = try ChessGame(fen: "4k3/8/8/8/8/8/P7/R3K3 w - - 99 80")
        XCTAssertTrue(game.makeMove(from: sq("a2"), to: sq("a3")))
        XCTAssertEqual(game.position.halfmoveClock, 0)
        XCTAssertNil(game.drawReason)
    }

    func testUndoRestoresClock() throws {
        let game = try ChessGame(fen: "4k3/8/8/8/8/8/8/R3K3 w - - 40 60")
        XCTAssertTrue(game.makeMove(from: sq("a1"), to: sq("a2")))
        XCTAssertEqual(game.position.halfmoveClock, 41)
        game.undo()
        XCTAssertEqual(game.position.halfmoveClock, 40)
    }

    func testThreefoldRepetition() throws {
        let game = ChessGame()
        let shuffle = ["Nf3", "Nf6", "Ng1", "Ng8"]

        for san in shuffle { XCTAssertTrue(game.makeMove(san: san), san) }
        XCTAssertNil(game.drawReason, "вторая встреча позиции ещё не ничья")

        for san in shuffle { XCTAssertTrue(game.makeMove(san: san), san) }
        XCTAssertEqual(game.drawReason, .threefoldRepetition)

        game.undo()
        XCTAssertNil(game.drawReason, "откат хода снимает ничью")
    }

    /// Мат важнее правила 50 ходов
    func testCheckmateIsNotADraw() throws {
        let mated = try ChessGame(fen: "R5k1/5ppp/8/8/8/8/8/6K1 b - - 100 90")
        XCTAssertTrue(mated.isCheckmate)
        XCTAssertNil(mated.drawReason)
    }

    func testStalemateReason() throws {
        let game = try ChessGame(fen: "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
        XCTAssertTrue(game.isStalemate)
        XCTAssertEqual(game.drawReason, .stalemate)
    }
}

final class FENTests: XCTestCase {

    func testHalfmoveClockRoundTrip() throws {
        let position = try FEN.parse("4k3/8/8/8/8/8/8/R3K3 w - - 37 60")
        XCTAssertEqual(position.halfmoveClock, 37)
        XCTAssertTrue(FEN.string(from: position).hasSuffix(" 37 1"))
    }

    func testShortFENHasZeroClock() throws {
        let position = try FEN.parse("4k3/8/8/8/8/8/8/R3K3 w - -")
        XCTAssertEqual(position.halfmoveClock, 0)
    }

    func testStartingPositionRoundTrip() throws {
        let position = try FEN.parse(FEN.startingPosition)
        XCTAssertEqual(FEN.string(from: position), FEN.startingPosition)
    }
}
