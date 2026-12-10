//
//  MoveGenerator.swift
//  ChessCore
//
//  Created by Anton Angel on 23/08/2026.
//

struct MoveGenerator {
    
//    MARK: - Root mover
    public static func pseudoLegalMoves(board: Board, position: Square, enPassantTarget: Square?, castlingRights: CastlingRights? = nil) -> Set<Square> {
        guard let piece = board[position] else { return [] }
        switch piece.type {
        case .queen: return queenMoves(position: position, board: board)
        case .king: return kingMoves(position: position, board: board, castlingRights: castlingRights)
        case .knight: return knightMoves(position: position, board: board)
        case .bishop: return bishopMoves(position: position, board: board)
        case .rook: return rookMoves(position: position, board: board)
        case .pawn: return pawnMoves(position: position, board: board, enPassantTarget: enPassantTarget)
        }
    }
    
    //    MARK: - Long movers
    
    
    public static func rookMoves(position:Square, board : Board) -> Set<Square> {
        var legalMoves : Set<Square> = []
        var deltas = [(0, 1), (0, -1), (1, 0), (-1, 0)]
        
        for (deltaRow, deltaCol) in deltas {
            legalMoves.formUnion(OneDirectionMoves(position: position, deltaRow: deltaRow, deltaCol: deltaCol, board: board))
        }
        return legalMoves
    }
    
    public static func bishopMoves(position:Square, board : Board) -> Set<Square> {
        var legalMoves : Set<Square> = []
        var deltas = [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        
        for (deltaRow, deltaCol) in deltas {
            legalMoves.formUnion(OneDirectionMoves(position: position, deltaRow: deltaRow, deltaCol: deltaCol, board: board))
        }
        return legalMoves
    }
    
    public static func queenMoves(position:Square, board : Board) -> Set<Square> {
        var legalMoves : Set<Square> = []
        legalMoves.formUnion(rookMoves(position: position, board: board))
        legalMoves.formUnion(bishopMoves(position: position, board: board))
        return legalMoves
    }
    
    private static func OneDirectionMoves(position : Square, deltaRow: Int, deltaCol: Int , board : Board) -> Set<Square> {
        var (posRow, posCol) = (position.row, position.col)
        var availableSquares : Set<Square> = []
        while (0..<8).contains(posRow), (0..<8).contains(posCol) {
            if (posRow, posCol) != (position.row, position.col) {
                if let metColor = board[Square(row: posRow, col: posCol)!]?.color {
                    if metColor != board[position]?.color {availableSquares.insert(Square(row: posRow, col: posCol)!)}
                    break
                } else {
                    availableSquares.insert(Square(row: posRow, col: posCol)!)
                }
            }
            posRow += deltaRow
            posCol += deltaCol
        }
        return availableSquares
    }
    
    //    MARK: - 8-movers
    
    public static func kingMoves(position: Square, board: Board, castlingRights: CastlingRights? = nil) -> Set<Square> {
        var moves: Set<Square> = []
        let deltas = [(1, -1), (1, 0), (1, 1), (0, -1), (0, 1), (-1, -1), (-1, 0), (-1, 1)]
        for (deltaRow, deltaCol) in deltas {
            if let move = moveAvailability(position: position, deltaRow: deltaRow, deltaCol: deltaCol, board: board) {
                moves.insert(move)
            }
        }
        if let castlingRights {
            moves.formUnion(castlingMoves(position: position, board: board, castlingRights: castlingRights))
        }
        return moves
    }
    public static func knightMoves(position:Square, board : Board) -> Set<Square> {
        var moves : Set<Square> = []
        let deltas = [(2, 1), (2, -1), (-2, 1),
                      (-2, -1),         (1, 2),
                      (1, -2), (-1, 2), (-1, -2)
        ]
        for (deltaRow, deltaCol) in deltas {
            if let move = moveAvailability(position: position, deltaRow: deltaRow, deltaCol: deltaCol, board: board) {
                moves.insert(move)
            }
        }
        return moves
        
    }
    public static func moveAvailability(position : Square, deltaRow: Int, deltaCol: Int , board : Board) -> Square? {
        let (checkingRow, checkingCol) = (position.row + deltaRow, position.col + deltaCol)
        if (0..<8).contains(checkingRow) && (0..<8).contains(checkingCol) {
            if let metPiece = board[Square(row:checkingRow, col: checkingCol)!] {
                if metPiece.color != board[position]?.color {
                    return Square(row:checkingRow, col: checkingCol)!
                } else { return nil }
            } else { return Square(row:checkingRow, col: checkingCol)!}
        } else {return nil}

    }
    
    //    MARK: - pawn moves
    
    public static func pawnMoves(position:Square, board : Board, enPassantTarget : Square?) ->Set<Square> {
        let color = board[position]!.color
        let direction = (color == .white) ? 1 : -1
        var moves : Set<Square> = []
        moves.formUnion(basicPawnMoves(position: position, board: board, direction: direction, color: color))
        moves.formUnion(capturingPawnMoves(position: position, board: board, direction: direction, color: color))
        moves.formUnion(enPassantPawnMove(position: position, direction: direction, enPassantTarget: enPassantTarget))
        return moves
        
    }
    
    public static func basicPawnMoves (position:Square, board : Board, direction : Int, color : PieceColor) -> Set<Square> {
        var moves : Set<Square> = []
        if !(0..<8).contains(position.row + direction){ return moves}
        if board[Square(row: position.row + direction, col: position.col)!] == nil {
            moves.insert(Square(row: position.row + direction, col: position.col)!)
            if !moves.isEmpty && ((position.row == 1 && color == .white) || (position.row == 6 && color == .black)) {
                if board[Square(row: position.row + (direction * 2), col: position.col)!] == nil {
                    moves.insert(Square(row: position.row + (direction * 2), col: position.col)!)
                }
            }
        }
        return moves
    }
    
    public static func capturingPawnMoves (position:Square, board : Board, direction : Int, color : PieceColor) -> Set<Square> {
        var moves : Set<Square> = []
        if !(0..<8).contains(position.row + direction){ return moves}
        if (0..<8).contains(position.col + 1) {
            if let metPiece = board[Square(row: position.row + direction, col: position.col + 1)!] {
                if metPiece.color != color {
                    moves.insert(Square(row: position.row + direction, col: position.col + 1)!)
                }
            }
        }
        if (0..<8).contains(position.col - 1) {
            if let metPiece = board[Square(row: position.row + direction, col: position.col - 1)!] {
                if metPiece.color != color {
                    moves.insert(Square(row: position.row + direction, col: position.col - 1)!)
                }
            }
        }
        return moves
    }
    
//    MARK: - special moves
    
    public static func castlingMoves(position: Square, board: Board, castlingRights: CastlingRights) -> Set<Square> {
        guard let king = board[position], king.type == .king else { return [] }
        guard !CheckDetector.isChecked(color: king.color, board: board) else { return [] }

        var moves: Set<Square> = []
        let row = position.row

        for side: CastleSide in [.kingside, .queenside] {
            guard let rookFile = castlingRights.rookFile(for: king.color, side: side) else { continue }

            let kingDestFile = side == .kingside ? 6 : 2
            let rookDestFile = side == .kingside ? 5 : 3
            let rookSquare = Square(row: row, col: rookFile)!
            let kingDest = Square(row: row, col: kingDestFile)!

            // все клетки, которые должны быть пусты (кроме текущих клеток короля/ладьи)
            let involvedFiles = Set([position.col, kingDestFile, rookFile, rookDestFile])
            let minFile = involvedFiles.min()!
            let maxFile = involvedFiles.max()!
            var pathClear = true
            for col in minFile...maxFile {
                let square = Square(row: row, col: col)!
                if square == position || square == rookSquare { continue }
                if board[square] != nil { pathClear = false; break }
            }
            guard pathClear else { continue }

            // король не должен проходить через атакованные клетки по пути
            let step = position.col < kingDestFile ? 1 : -1
            var safe = true
            var col = position.col
            while true {
                if CheckDetector.isSquareAttacked(Square(row: row, col: col)!, by: king.color.oppositeColor, board: board) {
                    safe = false; break
                }
                if col == kingDestFile { break }
                col += step
            }
            guard safe else { continue }

            moves.insert(kingDest)
        }

        return moves
    }
    
    public static func enPassantPawnMove(position: Square, direction: Int, enPassantTarget: Square?) -> Set<Square> {
        guard let enPassantTarget else {return []}
        if enPassantTarget.row == position.row + direction &&
            (enPassantTarget.col == position.col + 1 || enPassantTarget.col == position.col - 1) {
            return [enPassantTarget]
            
        } else {
            return []
        }
        
    }
    
    
}
