//
//  TwoPlayersViewModel.swift
//  HackaChess
//

import Foundation
import Observation
import ChessCore
import ChessUI

/// Партия двух людей на одном устройстве: без движка, звёзд и истории.
/// Незаконченная партия хранится ходами в UserDefaults.
@MainActor
@Observable
final class TwoPlayersViewModel: BoardDataSourceProtocol {

    enum Status: Equatable {
        case turn(PieceColor, isCheck: Bool)
        case checkmate(winner: PieceColor)
        case draw
    }

    static let movesKey = "twoPlayers.moves"

    let presenter = BoardPresenter()
    private(set) var status: Status = .turn(.white, isCheck: false)
    private(set) var canTakeBack = false

    @ObservationIgnored private var game = ChessGame()
    @ObservationIgnored private var moves: [String] = []
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // запись обрывается на первом ходе, который не проходит по правилам
        for text in defaults.stringArray(forKey: Self.movesKey) ?? [] {
            guard let move = UCIMove(text),
                  game.makeMove(from: move.from, to: move.to, promotion: move.promotion) else { break }
            moves.append(text)
        }
        presenter.rotatesBlackPieces = true
        presenter.dataSource = self
        presenter.resetBoard(lastMove: game.moveHistory.last)
        refresh()
    }

    // MARK: - BoardDataSourceProtocol

    var position: Position { game.position }

    var canInteract: Bool {
        if case .turn = status { return true }
        return false
    }

    func legalTargets(from square: Square) -> Set<Square> {
        game.allLegalMoves[square] ?? []
    }

    func handleMoveIntent(from: Square, to: Square, promotion: PieceType?) {
        guard canInteract,
              game.makeMove(from: from, to: to, promotion: promotion),
              let applied = game.moveHistory.last else { return }

        var chosen: PieceType?
        if case .promotion(let type) = applied.flag { chosen = type }
        moves.append(UCIMove(from: applied.from, to: applied.to, promotion: chosen).text)

        refresh()
        presenter.didApplyMove(applied)
        save()
    }

    // MARK: - Действия

    /// Отменяет один полуход — тот, что только что сделан
    func takeBack() {
        guard let undone = game.moveHistory.last, game.undo() else { return }
        moves.removeLast()
        refresh()
        presenter.didUndoMove(undone, lastMove: game.moveHistory.last)
        save()
    }

    func newGame() {
        game = ChessGame()
        moves = []
        refresh()
        presenter.resetBoard()
        save()
    }

    // MARK: - Внутреннее

    private func refresh() {
        if game.isCheckmate {
            status = .checkmate(winner: game.position.sideToMove.oppositeColor)
        } else if game.isDraw {
            status = .draw
        } else {
            status = .turn(game.position.sideToMove, isCheck: game.isCheck)
        }
        canTakeBack = !moves.isEmpty
    }

    private func save() {
        defaults.set(moves, forKey: Self.movesKey)
    }
}
