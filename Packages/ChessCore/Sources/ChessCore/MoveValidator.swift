//
//  MoveValidator.swift
//  ChessCore
//
//  Created by Anton Angel on 28/08/2026.
//

public enum MoveValidator {
    public static func legalMoves(from: Square, board: Board, enPassantTarget: Square?, castlingRights: CastlingRights? = nil) -> Set<Square> {
        guard let piece = board[from] else { return [] }
        let color = piece.color
        let rawMoves = MoveGenerator.pseudoLegalMoves(board: board, position: from, enPassantTarget: enPassantTarget, castlingRights: castlingRights)
        var legalMoves: Set<Square> = []
        for rawMove in rawMoves {
            var testBoard = board
            testBoard[from] = nil
            testBoard[rawMove] = board[from]
            // Взятие на проходе: убранная пешка стоит не на клетке назначения,
            // её нужно снять, иначе горизонтальная связка и шах от неё считаются неверно.
            if piece.type == .pawn,
               rawMove == enPassantTarget,
               rawMove.col != from.col,
               board[rawMove] == nil,
               let capturedSquare = Square(row: from.row, col: rawMove.col) {
                testBoard[capturedSquare] = nil
            }
            if !CheckDetector.isChecked(color: color, board: testBoard) {
                legalMoves.insert(rawMove)
            }
        }
        return legalMoves
    }
}
