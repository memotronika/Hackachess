//
//  Piece.swift
//  ChessCore
//
//  Created by Anton Angel on 23/08/2026.
//

public struct Piece : Hashable, Sendable {
    public let color : PieceColor
    public let type : PieceType
    public var fenChar: Character {
        color == .white ? Character(type.fenLetter.uppercased()) : type.fenLetter
    }
    public init(color: PieceColor, type: PieceType) {
        self.color = color
        self.type = type
    }
}

public enum PieceColor : String, Sendable {
    case black = "black"
    case white = "white"
    public var oppositeColor : PieceColor { self == .white ? .black : .white}

    
}

public enum PieceType : String, Sendable {
    case king = "king"
    case queen = "queen"
    case knight = "knight"
    case bishop = "bishop"
    case rook = "rook"
    case pawn = "pawn"
    
    public var fenLetter: Character {
        switch self {
        case .pawn: return "p"
        case .knight: return "n"
        case .bishop: return "b"
        case .rook: return "r"
        case .queen: return "q"
        case .king: return "k"
        }
    }

    public static func from(fenLetter: Character) -> PieceType? {
        switch Character(fenLetter.lowercased()) {
        case "p": return .pawn
        case "n": return .knight
        case "b": return .bishop
        case "r": return .rook
        case "q": return .queen
        case "k": return .king
        default: return nil
        }
    }
}

