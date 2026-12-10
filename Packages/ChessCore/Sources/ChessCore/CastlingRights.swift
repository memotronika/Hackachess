//
//  CastlingRights.swift
//  ChessCore
//
//  Created by Anton Angel on 27/08/2026.
//
public enum CastleSide {
    case kingside, queenside
}

public struct CastlingRights: Equatable {
    public var whiteKingStartFile: Int
    public var blackKingStartFile: Int
    public var whiteKingsideRookFile: Int?
    public var whiteQueensideRookFile: Int?
    public var blackKingsideRookFile: Int?
    public var blackQueensideRookFile: Int?

    public init(
        whiteKingStartFile: Int = 4,
        blackKingStartFile: Int = 4,
        whiteKingsideRookFile: Int? = 7,
        whiteQueensideRookFile: Int? = 0,
        blackKingsideRookFile: Int? = 7,
        blackQueensideRookFile: Int? = 0
    ) {
        self.whiteKingStartFile = whiteKingStartFile
        self.blackKingStartFile = blackKingStartFile
        self.whiteKingsideRookFile = whiteKingsideRookFile
        self.whiteQueensideRookFile = whiteQueensideRookFile
        self.blackKingsideRookFile = blackKingsideRookFile
        self.blackQueensideRookFile = blackQueensideRookFile
    }

    public func kingStartFile(for color: PieceColor) -> Int {
        color == .white ? whiteKingStartFile : blackKingStartFile
    }

    public func rookFile(for color: PieceColor, side: CastleSide) -> Int? {
        switch (color, side) {
        case (.white, .kingside): return whiteKingsideRookFile
        case (.white, .queenside): return whiteQueensideRookFile
        case (.black, .kingside): return blackKingsideRookFile
        case (.black, .queenside): return blackQueensideRookFile
        }
    }

    public mutating func revokeKingside(for color: PieceColor) {
        if color == .white { whiteKingsideRookFile = nil } else { blackKingsideRookFile = nil }
    }

    public mutating func revokeQueenside(for color: PieceColor) {
        if color == .white { whiteQueensideRookFile = nil } else { blackQueensideRookFile = nil }
    }

    public mutating func revokeAll(for color: PieceColor) {
        revokeKingside(for: color)
        revokeQueenside(for: color)
    }
}
