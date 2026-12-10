//
//  Chess960.swift
//  ChessCore
//
//  Created by Anton Angel on 28/08/2026.
//

public enum Chess960 {

    // Scharnagl numbering: 0...959 — все валидные стартовые расстановки
    public static func backRank(for number: Int) -> [PieceType] {
        var files: [PieceType?] = Array(repeating: nil, count: 8)
        var n = max(0, min(959, number))

        // 1. Слон на светлой клетке (нечётные файлы)
        files[(n % 4) * 2 + 1] = .bishop
        n /= 4

        // 2. Слон на тёмной клетке (чётные файлы)
        files[(n % 4) * 2] = .bishop
        n /= 4

        // 3. Ферзь на одну из 6 оставшихся
        let freeForQueen = files.indices.filter { files[$0] == nil }
        files[freeForQueen[n % 6]] = .queen
        n /= 6

        // 4. Кони — по таблице размещений среди оставшихся 5
        let knightPlacements = [(0,1),(0,2),(0,3),(0,4),(1,2),(1,3),(1,4),(2,3),(2,4),(3,4)]
        let freeForKnights = files.indices.filter { files[$0] == nil }
        let (first, second) = knightPlacements[n % 10]
        files[freeForKnights[first]] = .knight
        files[freeForKnights[second]] = .knight

        // 5. Оставшиеся три клетки: ладья, король, ладья (слева направо)
        let remaining = files.indices.filter { files[$0] == nil }
        files[remaining[0]] = .rook
        files[remaining[1]] = .king
        files[remaining[2]] = .rook

        return files.compactMap { $0 }
    }

    public static func position(number: Int? = nil) -> Position {
        let n = number ?? Int.random(in: 0...959)
        let backRank = self.backRank(for: n)

        var board = Board.empty()
        for col in 0..<8 {
            board[Square(row: 0, col: col)!] = Piece(color: .white, type: backRank[col])
            board[Square(row: 1, col: col)!] = Piece(color: .white, type: .pawn)
            board[Square(row: 6, col: col)!] = Piece(color: .black, type: .pawn)
            board[Square(row: 7, col: col)!] = Piece(color: .black, type: backRank[col])
        }

        let kingFile = backRank.firstIndex(of: .king)!
        let rookFiles = backRank.indices.filter { backRank[$0] == .rook }
        let kingsideRook = rookFiles.filter { $0 > kingFile }.min()
        let queensideRook = rookFiles.filter { $0 < kingFile }.max()

        let rights = CastlingRights(
            whiteKingStartFile: kingFile,
            blackKingStartFile: kingFile,
            whiteKingsideRookFile: kingsideRook,
            whiteQueensideRookFile: queensideRook,
            blackKingsideRookFile: kingsideRook,
            blackQueensideRookFile: queensideRook
        )

        return Position(board: board, sideToMove: .white, enPassantTarget: nil, castlingRights: rights)
    }
}
