//
//  Board.swift
//  ChessCore
//
//  Created by Anton Angel on 23/08/2026.
//

public struct Board {
    public var squares : [[Piece?]]
    
    public init(squares : [[Piece?]]) {
        self.squares = squares
    }
    
    private init () {
        self.squares = Array(repeating: Array(repeating: nil, count: 8), count: 8)
    }
    
    
    public static func empty() -> Board {
        return Board()
    }
    
    public static func classicStart() -> Board {
        var board = Board.empty()
        for row in 0..<8 {
            let pieceColor : PieceColor = row < 4 ? .white : .black
            for col in 0..<8 {
                if row == 1 || row == 6 {
                    let pieceType : PieceType = .pawn
                    board[Square(row: row, col: col)!] = Piece(color: pieceColor, type: pieceType)
                }
                else if row == 0 || row == 7 {
                    if col == 0 || col == 7 {
                        let pieceType : PieceType = .rook
                        board[Square(row: row, col: col)!] = Piece(color: pieceColor, type: pieceType)
                    } else if col == 1 || col == 6 {
                        let pieceType : PieceType = .knight
                        board[Square(row: row, col: col)!] = Piece(color: pieceColor, type: pieceType)
                    } else if col == 2 || col == 5 {
                        let pieceType : PieceType = .bishop
                        board[Square(row: row, col: col)!] = Piece(color: pieceColor, type: pieceType)
                    } else if col == 3 {
                        let pieceType : PieceType = .queen
                        board[Square(row: row, col: col)!] = Piece(color: pieceColor, type: pieceType)
                    } else if col == 4 {
                        let pieceType : PieceType = .king
                        board[Square(row: row, col: col)!] = Piece(color: pieceColor, type: pieceType)
                    }
                    
                }
            }
        }
        return board
    }
}

extension Board {
    public subscript(square:Square) -> Piece? {
        get {
            squares[square.row][square.col]
        }
        set {
            squares[square.row][square.col] = newValue
        }
        
    }
    public func firstSquare(where predicate: (Piece) -> Bool) -> Square? {
        for row in 0..<8 {
            for col in 0..<8 {
                let square = Square(row: row, col: col)!
                if let piece = self[square], predicate(piece) {
                    return square
                }
            }
        }
        return nil
    }
}

extension Board : CustomStringConvertible {
    public var description : String {
        var res = ""
        
        for row in squares.reversed() {
            for piece in row {
                if piece == nil {
                    res += "X"
                } else {
                    let color = piece!.color
                    let type = piece!.type
                    
                    if color == .white { res += type.rawValue.uppercased()}
                    else {res += type.rawValue}
                    
                }
            }
            res += "\n"
        }
        
        return res
    }
}
