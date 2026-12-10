//
//  Position.swift
//  ChessCore
//
//  Created by Anton Angel on 27/08/2026.
//


    
public struct Position {
    public var board: Board
    public var sideToMove: PieceColor
    public var enPassantTarget: Square?
    public var castlingRights: CastlingRights

    /// Полуходы с последнего взятия или хода пешки — для правила 50 ходов.
    /// Ход пешки и взятие необратимы, поэтому позиции до них повториться
    /// уже не могут: по этому счётчику заодно ограничивается поиск повторений.
    public var halfmoveClock: Int

    public init(
        board: Board,
        sideToMove: PieceColor,
        enPassantTarget: Square? = nil,
        castlingRights: CastlingRights = CastlingRights(),
        halfmoveClock: Int = 0
    ) {
        self.board = board
        self.sideToMove = sideToMove
        self.enPassantTarget = enPassantTarget
        self.castlingRights = castlingRights
        self.halfmoveClock = halfmoveClock
    }
}
    

