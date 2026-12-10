//
//  FEN.swift
//  ChessCore
//
//  Created by Anton Angel on 28/08/2026.
//

public enum FENError: Error {
    case invalidFormat
    case invalidPiecePlacement
}

public enum FEN {

    public static let startingPosition = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

    // MARK: - Parsing

    public static func parse(_ fen: String) throws -> Position {
        let parts = fen.split(separator: " ").map(String.init)
        guard parts.count >= 4 else { throw FENError.invalidFormat }

        let board = try parseBoard(parts[0])
        let sideToMove: PieceColor = parts[1] == "w" ? .white : .black
        let castlingRights = parseCastling(parts[2], board: board)
        let enPassant = parts[3] == "-" ? nil : Square.from(algebraic: parts[3])
        // пятое поле необязательно: короткие FEN без счётчиков тоже принимаются
        let halfmoveClock = parts.count > 4 ? max(0, Int(parts[4]) ?? 0) : 0

        return Position(
            board: board,
            sideToMove: sideToMove,
            enPassantTarget: enPassant,
            castlingRights: castlingRights,
            halfmoveClock: halfmoveClock
        )
    }

    private static func parseBoard(_ placement: String) throws -> Board {
        let rows = placement.split(separator: "/")
        guard rows.count == 8 else { throw FENError.invalidPiecePlacement }

        var board = Board.empty()
        for (index, rowString) in rows.enumerated() {
            let row = 7 - index  // FEN начинается с 8-й горизонтали
            var col = 0
            for char in rowString {
                if let emptyCount = char.wholeNumberValue {
                    col += emptyCount
                } else {
                    guard let type = PieceType.from(fenLetter: char),
                          let square = Square(row: row, col: col) else {
                        throw FENError.invalidPiecePlacement
                    }
                    let color: PieceColor = char.isUppercase ? .white : .black
                    board[square] = Piece(color: color, type: type)
                    col += 1
                }
            }
            guard col == 8 else { throw FENError.invalidPiecePlacement }
        }
        return board
    }

    private static func parseCastling(_ string: String, board: Board) -> CastlingRights {
        let whiteKingFile = board.firstSquare { $0.color == .white && $0.type == .king }?.col ?? 4
        let blackKingFile = board.firstSquare { $0.color == .black && $0.type == .king }?.col ?? 4

        var rights = CastlingRights(
            whiteKingStartFile: whiteKingFile,
            blackKingStartFile: blackKingFile,
            whiteKingsideRookFile: nil,
            whiteQueensideRookFile: nil,
            blackKingsideRookFile: nil,
            blackQueensideRookFile: nil
        )

        guard string != "-" else { return rights }

        for char in string {
            switch char {
            case "K": rights.whiteKingsideRookFile = findRook(board: board, row: 0, kingFile: whiteKingFile, side: .kingside)
            case "Q": rights.whiteQueensideRookFile = findRook(board: board, row: 0, kingFile: whiteKingFile, side: .queenside)
            case "k": rights.blackKingsideRookFile = findRook(board: board, row: 7, kingFile: blackKingFile, side: .kingside)
            case "q": rights.blackQueensideRookFile = findRook(board: board, row: 7, kingFile: blackKingFile, side: .queenside)
            default:
                // Shredder-FEN / X-FEN: буква файла ладьи напрямую (Chess960)
                guard let ascii = Character(char.lowercased()).asciiValue, char.isLetter else { continue }
                let file = Int(ascii) - 97
                guard (0..<8).contains(file) else { continue }
                if char.isUppercase {
                    if file > whiteKingFile { rights.whiteKingsideRookFile = file }
                    else { rights.whiteQueensideRookFile = file }
                } else {
                    if file > blackKingFile { rights.blackKingsideRookFile = file }
                    else { rights.blackQueensideRookFile = file }
                }
            }
        }

        return rights
    }

    // Ищет ближайшую к краю доски ладью от короля в заданную сторону
    private static func findRook(board: Board, row: Int, kingFile: Int, side: CastleSide) -> Int? {
        let files: [Int] = side == .kingside
            ? Array(((kingFile + 1)..<8)).reversed()
            : Array(0..<kingFile)
        for file in files {
            guard let square = Square(row: row, col: file) else { continue }
            if let piece = board[square], piece.type == .rook {
                return file
            }
        }
        return nil
    }

    // MARK: - Export

    public static func string(from position: Position) -> String {
        let placement = boardString(position.board)
        let side = position.sideToMove == .white ? "w" : "b"
        let castling = castlingString(position.castlingRights)
        let enPassant = position.enPassantTarget?.algebraic ?? "-"
        return "\(placement) \(side) \(castling) \(enPassant) \(position.halfmoveClock) 1"
    }

    private static func boardString(_ board: Board) -> String {
        var rows: [String] = []
        for row in stride(from: 7, through: 0, by: -1) {
            var rowString = ""
            var emptyCount = 0
            for col in 0..<8 {
                let square = Square(row: row, col: col)!
                if let piece = board[square] {
                    if emptyCount > 0 {
                        rowString += "\(emptyCount)"
                        emptyCount = 0
                    }
                    rowString.append(piece.fenChar)
                } else {
                    emptyCount += 1
                }
            }
            if emptyCount > 0 { rowString += "\(emptyCount)" }
            rows.append(rowString)
        }
        return rows.joined(separator: "/")
    }

    private static func castlingString(_ rights: CastlingRights) -> String {
        var result = ""
        if rights.whiteKingsideRookFile != nil { result += "K" }
        if rights.whiteQueensideRookFile != nil { result += "Q" }
        if rights.blackKingsideRookFile != nil { result += "k" }
        if rights.blackQueensideRookFile != nil { result += "q" }
        return result.isEmpty ? "-" : result
    }
}
