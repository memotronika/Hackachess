//
//  Move.swift
//  ChessCore
//
//  Created by Anton Angel on 28/08/2026.
//

public enum MoveFlag: Equatable {
    case normal
    case doublePawnPush
    case enPassant
    case castleKingside
    case castleQueenside
    case promotion(PieceType)
}

public struct Move: Hashable {
    public let from: Square
    public let to: Square
    public let movingPiece: Piece
    public let capturedPiece: Piece?
    public let capturedSquare: Square?
    public let flag: MoveFlag

    public init(from: Square, to: Square, movingPiece: Piece, capturedPiece: Piece? = nil, capturedSquare: Square? = nil, flag: MoveFlag = .normal) {
        self.from = from
        self.to = to
        self.movingPiece = movingPiece
        self.capturedPiece = capturedPiece
        self.capturedSquare = capturedSquare
        self.flag = flag
    }
}

extension MoveFlag: Hashable {}
