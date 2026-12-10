//
//  TwoPlayersTests.swift
//  HackaChessTests
//

import Foundation
import Testing
import UIKit
import ChessCore
import ChessUI
@testable import HackaChess

@Suite("Two players on one device")
@MainActor
struct TwoPlayersTests {

    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "tests.\(UUID().uuidString)"))
    }

    private func play(_ moves: [String], in game: TwoPlayersViewModel) throws {
        for text in moves {
            let move = try #require(UCIMove(text))
            game.handleMoveIntent(from: move.from, to: move.to, promotion: move.promotion)
        }
    }

    @Test("White stays at the bottom, black pieces face the opponent")
    func orientation() throws {
        let game = TwoPlayersViewModel(defaults: try makeDefaults())

        #expect(game.presenter.rotatesBlackPieces)
        #expect(!game.presenter.isFlipped)
    }

    @Test("Players move in turn, only their own pieces")
    func turns() throws {
        let game = TwoPlayersViewModel(defaults: try makeDefaults())
        let e7 = try #require(Square.from(algebraic: "e7"))

        #expect(game.status == .turn(.white, isCheck: false))
        #expect(game.legalTargets(from: e7).isEmpty)

        try play(["e2e4"], in: game)

        #expect(game.status == .turn(.black, isCheck: false))
        #expect(!game.legalTargets(from: e7).isEmpty)
    }

    @Test("Checkmate ends the game")
    func checkmate() throws {
        let game = TwoPlayersViewModel(defaults: try makeDefaults())

        try play(["f2f3", "e7e5", "g2g4", "d8h4"], in: game)

        #expect(game.status == .checkmate(winner: .black))
        #expect(!game.canInteract)
    }

    @Test("Takeback returns one half-move")
    func takeBack() throws {
        let game = TwoPlayersViewModel(defaults: try makeDefaults())
        #expect(!game.canTakeBack)

        try play(["e2e4", "e7e5"], in: game)
        game.takeBack()

        #expect(game.status == .turn(.black, isCheck: false))
        #expect(game.canTakeBack)
    }

    @Test("The unfinished game survives a relaunch, a new game clears it")
    func persistence() throws {
        let defaults = try makeDefaults()
        try play(["e2e4", "e7e5", "g1f3"], in: TwoPlayersViewModel(defaults: defaults))

        let restored = TwoPlayersViewModel(defaults: defaults)
        #expect(restored.status == .turn(.black, isCheck: false))

        restored.newGame()
        #expect(!restored.canTakeBack)
        #expect(!TwoPlayersViewModel(defaults: defaults).canTakeBack)
    }

    @Test("Every piece of every added set is bundled", arguments: ["minimal", "cartoon"])
    func pieceSets(id: String) throws {
        #expect(PieceSet.all.contains { $0.id == id })
        let url = try #require(Bundle.main.url(forResource: "ChessUI_ChessUI", withExtension: "bundle"))
        let bundle = try #require(Bundle(url: url))

        for color in ["white", "black"] {
            for type in ["king", "queen", "rook", "bishop", "knight", "pawn"] {
                let name = "\(id)-\(color)-\(type)"
                #expect(UIImage(named: name, in: bundle, with: nil) != nil, "\(name)")
            }
        }
    }
}
