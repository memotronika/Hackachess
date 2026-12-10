//
//  ChessDetector.swift
//  ChessCore
//
//  Created by Anton Angel on 28/08/2026.
//

public enum CheckDetector {
    //    MARK: - Entry point
    
    public static func isSquareAttacked(_ square: Square, by attacker: PieceColor, board: Board) -> Bool {
        isAttackedByRookOrQueen(square, by: attacker, board: board) ||
        isAttackedByBishopOrQueen(square, by: attacker, board: board) ||
        isAttackedByKnight(square, by: attacker, board: board) ||
        isAttackedByKing(square, by: attacker, board: board) ||
        isAttackedByPawn(square, by: attacker, board: board)
    }
    
    public static func findKing(color: PieceColor, board: Board) -> Square? {
        for row in 0..<8 {
            for col in 0..<8 {
                if let piece = board[Square(row: row, col: col)!],
                   piece.type == .king,
                   piece.color == color {
                    return Square(row: row, col: col)
                }
            }
        }
        return nil
    }
    
    public static func isChecked(color: PieceColor, board: Board) -> Bool {
        guard let kingSquare = findKing(color: color, board: board) else { return false }
        return isSquareAttacked(kingSquare, by: color.oppositeColor, board: board)
    }
    
    //    MARK: - Sliding attacks (rook / bishop / queen)
    
    private static func isAttackedBySlider(
        _ square: Square,
        by attacker: PieceColor,
        board: Board,
        deltaRow: Int,
        deltaCol: Int,
        types: Set<PieceType>
    ) -> Bool {
        var (row, col) = (square.row + deltaRow, square.col + deltaCol)
        while (0..<8).contains(row) && (0..<8).contains(col) {
            if let piece = board[Square(row: row, col: col)!] {
                return piece.color == attacker && types.contains(piece.type)
            }
            row += deltaRow
            col += deltaCol
        }
        return false
    }
    
    private static func isAttackedByRookOrQueen(_ square: Square, by attacker: PieceColor, board: Board) -> Bool {
        let deltas = [(0, 1), (0, -1), (1, 0), (-1, 0)]
        return deltas.contains {
            isAttackedBySlider(square, by: attacker, board: board, deltaRow: $0.0, deltaCol: $0.1, types: [.rook, .queen])
        }
    }
    
    private static func isAttackedByBishopOrQueen(_ square: Square, by attacker: PieceColor, board: Board) -> Bool {
        let deltas = [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        return deltas.contains {
            isAttackedBySlider(square, by: attacker, board: board, deltaRow: $0.0, deltaCol: $0.1, types: [.bishop, .queen])
        }
    }
    
    //    MARK: - Knight attacks
    
    private static func isAttackedByKnight(_ square: Square, by attacker: PieceColor, board: Board) -> Bool {
        let deltas = [(2, 1), (2, -1), (-2, 1), (-2, -1), (1, 2), (1, -2), (-1, 2), (-1, -2)]
        for (deltaRow, deltaCol) in deltas {
            let (row, col) = (square.row + deltaRow, square.col + deltaCol)
            guard (0..<8).contains(row), (0..<8).contains(col) else { continue }
            if let piece = board[Square(row: row, col: col)!], piece.color == attacker, piece.type == .knight {
                return true
            }
        }
        return false
    }
    
    //    MARK: - King attacks
    
    private static func isAttackedByKing(_ square: Square, by attacker: PieceColor, board: Board) -> Bool {
        let deltas = [(1, -1), (1, 0), (1, 1), (0, -1), (0, 1), (-1, -1), (-1, 0), (-1, 1)]
        for (deltaRow, deltaCol) in deltas {
            let (row, col) = (square.row + deltaRow, square.col + deltaCol)
            guard (0..<8).contains(row), (0..<8).contains(col) else { continue }
            if let piece = board[Square(row: row, col: col)!], piece.color == attacker, piece.type == .king {
                return true
            }
        }
        return false
    }
    
    //    MARK: - Pawn attacks
    
    private static func isAttackedByPawn(_ square: Square, by attacker: PieceColor, board: Board) -> Bool {
        // атакующая пешка стоит "позади" по направлению своего хода
        let direction = attacker == .white ? -1 : 1
        for deltaCol in [-1, 1] {
            let (row, col) = (square.row + direction, square.col + deltaCol)
            guard (0..<8).contains(row), (0..<8).contains(col) else { continue }
            if let piece = board[Square(row: row, col: col)!], piece.color == attacker, piece.type == .pawn {
                return true
            }
        }
        return false
    }
}

