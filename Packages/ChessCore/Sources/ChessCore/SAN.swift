//
//  SAN.swift
//  ChessCore
//
//  Created by Anton Angel on 28/08/2026.
//

public enum SAN {

    public static func string(for move: Move, in position: Position) -> String {
        // Рокировка — особый случай, записывается без фигуры и клеток
        if move.flag == .castleKingside { return withSuffix("O-O", move: move, position: position) }
        if move.flag == .castleQueenside { return withSuffix("O-O-O", move: move, position: position) }

        var result = ""
        let piece = move.movingPiece
        let isCapture = move.capturedPiece != nil

        if piece.type == .pawn {
            // Пешка: при взятии указывается файл откуда («exd5»)
            if isCapture {
                result += String(fileLetter(move.from.col))
            }
        } else {
            result += String(piece.type.fenLetter).uppercased()
            result += disambiguation(for: move, in: position)
        }

        if isCapture { result += "x" }
        result += move.to.algebraic

        if case .promotion(let type) = move.flag {
            result += "=" + String(type.fenLetter).uppercased()
        }

        return withSuffix(result, move: move, position: position)
    }

    // Определяет, нужно ли уточнение (файл/горизонталь/обе координаты)
    private static func disambiguation(for move: Move, in position: Position) -> String {
        var competitors: [Square] = []

        for row in 0..<8 {
            for col in 0..<8 {
                guard let square = Square(row: row, col: col), square != move.from else { continue }
                guard let piece = position.board[square],
                      piece.type == move.movingPiece.type,
                      piece.color == move.movingPiece.color else { continue }

                let moves = MoveValidator.legalMoves(
                    from: square,
                    board: position.board,
                    enPassantTarget: position.enPassantTarget,
                    castlingRights: position.castlingRights
                )
                if moves.contains(move.to) { competitors.append(square) }
            }
        }

        guard !competitors.isEmpty else { return "" }

        let sameFile = competitors.contains { $0.col == move.from.col }
        let sameRank = competitors.contains { $0.row == move.from.row }

        if !sameFile { return String(fileLetter(move.from.col)) }
        if !sameRank { return String(move.from.row + 1) }
        return move.from.algebraic
    }

    // Добавляет + (шах) или # (мат) в конец записи
    private static func withSuffix(_ san: String, move: Move, position: Position) -> String {
        var testPosition = position

        if let capturedSquare = move.capturedSquare {
            testPosition.board[capturedSquare] = nil
        }
        testPosition.board[move.from] = nil

        if case .promotion(let type) = move.flag {
            testPosition.board[move.to] = Piece(color: move.movingPiece.color, type: type)
        } else {
            testPosition.board[move.to] = move.movingPiece
        }

        let opponent = move.movingPiece.color.oppositeColor
        guard CheckDetector.isChecked(color: opponent, board: testPosition.board) else { return san }

        testPosition.sideToMove = opponent
        let hasEscape = (0..<8).contains { row in
            (0..<8).contains { col in
                guard let square = Square(row: row, col: col),
                      let piece = testPosition.board[square],
                      piece.color == opponent else { return false }
                return !MoveValidator.legalMoves(
                    from: square,
                    board: testPosition.board,
                    enPassantTarget: testPosition.enPassantTarget,
                    castlingRights: testPosition.castlingRights
                ).isEmpty
            }
        }

        return san + (hasEscape ? "+" : "#")
    }

    private static func fileLetter(_ col: Int) -> Character {
        Character(UnicodeScalar(UInt8(97 + col)))
    }
}
