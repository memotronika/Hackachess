//
//  Square.swift
//  ChessCore
//
//  Created by Anton Angel on 23/08/2026.
import Foundation

public struct Square: Hashable, Sendable {
    public let row : Int
    public let col : Int
    
    public init?(row: Int, col: Int) {
        if (0..<8).contains(row) && (0..<8).contains(col) {
            self.row = row
            self.col = col
        } else {
            return nil
        }
    }
    
    public var algebraic: String {
        let file = Character(UnicodeScalar(UInt8(97 + col)))
        return "\(file)\(row + 1)"
    }

    public static func from(algebraic: String) -> Square? {
        guard algebraic.count == 2 else { return nil }
        let chars = Array(algebraic.lowercased())
        guard let fileAscii = chars[0].asciiValue, chars[0].isLetter,
              let rank = chars[1].wholeNumberValue else { return nil }
        return Square(row: rank - 1, col: Int(fileAscii) - 97)
    }
    
}
