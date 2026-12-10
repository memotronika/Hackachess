//
//  UCIMove.swift
//  ChessCore
//

import Foundation

/// Ход в формате UCI: откуда, куда, во что превращаем.
/// Именно так решения приходят из датасета Lichess и из движка.
/// Общий тип для всех фич: между ними ходят только простые типы ChessCore.
public struct UCIMove: Equatable, Hashable, Sendable {
    public let from: Square
    public let to: Square
    public let promotion: PieceType?

    public init(from: Square, to: Square, promotion: PieceType? = nil) {
        self.from = from
        self.to = to
        self.promotion = promotion
    }

    /// Разбирает "e2e4" или "e7e8q"
    public init?(_ text: String) {
        guard text.count == 4 || text.count == 5 else { return nil }

        let characters = Array(text)
        guard let from = Square.from(algebraic: String(characters[0...1])),
              let to = Square.from(algebraic: String(characters[2...3])) else {
            return nil
        }

        var promotion: PieceType?
        if characters.count == 5 {
            guard let type = PieceType.from(fenLetter: characters[4]) else { return nil }
            promotion = type
        }

        self.init(from: from, to: to, promotion: promotion)
    }

    public var text: String {
        var result = from.algebraic + to.algebraic
        if let promotion { result.append(promotion.fenLetter) }
        return result
    }
}
