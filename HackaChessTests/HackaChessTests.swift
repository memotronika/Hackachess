//
//  HackaChessTests.swift
//  HackaChessTests
//

import Foundation
import Testing
import BotsDomain
import BotsPresentation
import ChessCore
import ChessUI
@testable import HackaChess

@Suite("App composition and settings", .serialized)
@MainActor
struct HackaChessTests {

    private func makeDefaults() throws -> UserDefaults {
        let name = "tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test("Stars and unfinished games survive a relaunch")
    func progressIsStoredLocally() async throws {
        let defaults = try makeDefaults()
        let bot = try #require(BotCatalogue.all.first)
        let first = AppDependencies(defaults: defaults)
        await first.botStore(isBlindfold: false).record(botID: bot.id, stars: 4)
        await first.botStore(isBlindfold: false).setActiveGame(.new(bot: bot, userIsWhite: true))

        let relaunched = AppDependencies(defaults: defaults).botStore(isBlindfold: false)

        #expect(await relaunched.progress().stars(for: bot.id) == 4)
        #expect(await relaunched.activeGame()?.botID == bot.id)
    }

    @Test("A blindfold game does not overwrite the game on the board and gives no stars")
    func blindfoldIsSeparate() async throws {
        let dependencies = AppDependencies(defaults: try makeDefaults())
        let board = dependencies.botStore(isBlindfold: false)
        let blindfold = dependencies.botStore(isBlindfold: true)
        let boardGame = BotGameSnapshot.new(bot: .custom(elo: 800), userIsWhite: true)
        let blindGame = BotGameSnapshot.new(bot: .custom(elo: 1200), userIsWhite: false)

        await board.setActiveGame(boardGame)
        await blindfold.setActiveGame(blindGame)
        await blindfold.record(botID: "timka", stars: 5)

        #expect(await board.activeGame() == boardGame)
        #expect(await blindfold.activeGame() == blindGame)
        #expect(await board.progress().stars(for: "timka") == 0)
    }

    @Test("A chosen language is remembered, automatic clears it")
    func languageIsRemembered() throws {
        let defaults = try makeDefaults()
        let store = AppLanguageStore(defaults: defaults)
        defer { store.select(nil) }

        store.select("uk")
        #expect(AppLanguageStore(defaults: defaults).selected == "uk")

        store.select(nil)
        #expect(AppLanguageStore(defaults: defaults).selected == nil)
    }

    @Test("Every app string is translated into every supported language",
          arguments: AppLanguageStore.supported)
    func stringsAreTranslated(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let missing = "<missing>"

        for key in AppL10n.allCases {
            let value = bundle.localizedString(forKey: key.rawValue, value: missing, table: nil)
            #expect(value != missing && value != key.rawValue, "\(language): \(key.rawValue)")
        }
    }

    @Test("The engine license text ships with the app")
    func licenseIsBundled() throws {
        for notice in ThirdPartyNotice.components {
            let file = try #require(notice.file)
            #expect(Bundle.main.url(forResource: file, withExtension: "txt") != nil, "\(file)")
        }
    }

    private final class BotsRoutingMock: BotsRouting {
        func closeBots() {}
    }

    /// Polls until the condition holds; the engine answers asynchronously.
    private func wait(for condition: () async -> Bool) async throws {
        for _ in 0..<200 {
            if await condition() { return }
            try await Task.sleep(for: .milliseconds(50))
        }
        Issue.record("Timed out")
    }

    private func resumeGame(_ snapshot: BotGameSnapshot, in dependencies: AppDependencies) async throws -> BotGameViewModel {
        await dependencies.botStore(isBlindfold: false).setActiveGame(snapshot)
        let picker = dependencies.makeBotPickerViewModel(router: BotsRoutingMock(), isBlindfold: false)
        await picker.reload()
        picker.resume()
        return try #require(picker.game)
    }

    @Test("A clean win gives five stars and clears the unfinished game")
    func winIsRecorded() async throws {
        let dependencies = AppDependencies(defaults: try makeDefaults())
        let bot = try #require(BotCatalogue.all.first)
        var snapshot = BotGameSnapshot.new(bot: bot, userIsWhite: false)
        snapshot.moves = ["f2f3", "e7e5", "g2g4"]
        let game = try await resumeGame(snapshot, in: dependencies)
        defer { game.stop() }
        await game.start()

        #expect(game.play(notation: "Qh4") == nil)

        let store = dependencies.botStore(isBlindfold: false)
        try await wait { await store.progress().stars(for: bot.id) == 5 }
        try await wait { await store.activeGame() == nil }
        guard case .finished(.userWon) = game.state else {
            Issue.record("Unexpected state \(game.state)")
            return
        }
    }

    @Test("The real engine starts and makes the first move")
    func engineMoves() async throws {
        let dependencies = AppDependencies(defaults: try makeDefaults())
        let snapshot = BotGameSnapshot.new(bot: .custom(elo: 2000), userIsWhite: false)
        let game = try await resumeGame(snapshot, in: dependencies)
        defer { game.stop() }

        await game.start()

        #expect(game.state == .userTurn)
        #expect(game.moveList.count == 1)
    }

    @Test("Hint and takeback cost stars, an illegal move is refused, resigning clears the game")
    func gameActions() async throws {
        let dependencies = AppDependencies(defaults: try makeDefaults())
        let bot = try #require(BotCatalogue.all.first)
        var snapshot = BotGameSnapshot.new(bot: bot, userIsWhite: true)
        snapshot.moves = ["e2e4", "e7e5"]
        let game = try await resumeGame(snapshot, in: dependencies)
        defer { game.stop() }
        await game.start()
        let store = dependencies.botStore(isBlindfold: false)

        #expect(game.play(notation: "e4") != nil)
        await game.takeHint()
        await game.takeBack()

        #expect(game.moveList.isEmpty)
        #expect(await store.activeGame()?.starsIfWon == 3)

        await game.resign()

        #expect(game.state == .finished(.botWon))
        #expect(await store.activeGame() == nil)
        #expect(await store.progress().stars(for: bot.id) == 0)
    }

    @Test("Arrows are drawn in draw mode and cleared by the next move, a takeback or the end of the game")
    func arrows() async throws {
        let dependencies = AppDependencies(defaults: try makeDefaults())
        let bot = try #require(BotCatalogue.all.first)
        var snapshot = BotGameSnapshot.new(bot: bot, userIsWhite: true)
        snapshot.moves = ["e2e4", "e7e5"]
        let game = try await resumeGame(snapshot, in: dependencies)
        defer { game.stop() }
        await game.start()
        let from = try #require(Square(row: 0, col: 6))
        let to = try #require(Square(row: 2, col: 5))
        func draw() {
            game.presenter.drawBegan(on: from)
            game.presenter.drawChanged(over: to)
            game.presenter.drawEnded()
        }

        #expect(game.canDrawArrows)
        game.toggleArrows()
        #expect(game.isDrawingArrows)
        draw()
        game.toggleArrows()
        #expect(!game.isDrawingArrows)
        #expect(game.presenter.arrows.count == 1)

        await game.takeBack()
        #expect(game.presenter.arrows.isEmpty)

        draw()
        #expect(game.play(notation: "e4") == nil)
        #expect(game.presenter.arrows.isEmpty)

        // resign is only offered on the user's turn; also leaves no search running
        try await wait(for: { game.state == .userTurn })
        game.toggleArrows()
        await game.resign()
        #expect(!game.isDrawingArrows)
        #expect(!game.canDrawArrows)
    }
}
