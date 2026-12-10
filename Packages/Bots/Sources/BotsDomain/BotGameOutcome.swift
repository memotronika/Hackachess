//
//  BotGameOutcome.swift
//  BotsDomain
//

import Foundation
import ChessCore

/// Чем закончилась партия с ботом.
public enum BotGameOutcome: Equatable, Sendable {
    case userWon(stars: Int)
    case botWon
    case draw

    /// Итог позиции или nil, если партия продолжается.
    ///
    /// Мат ставит тот, кто только что сходил, — значит проиграл тот,
    /// чья очередь. Ничья — пат, повторение, правило 50 ходов,
    /// недостаток материала.
    public static func evaluate(
        _ game: ChessGame,
        userColor: PieceColor,
        snapshot: BotGameSnapshot
    ) -> BotGameOutcome? {
        if game.isCheckmate {
            return game.position.sideToMove == userColor
                ? .botWon
                : .userWon(stars: snapshot.starsIfWon)
        }
        if game.isDraw {
            return .draw
        }
        return nil
    }
}
