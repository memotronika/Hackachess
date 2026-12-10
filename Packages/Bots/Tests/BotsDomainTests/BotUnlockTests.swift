//
//  BotUnlockTests.swift
//  BotsDomainTests
//

import Testing
@testable import BotsDomain

@Suite("Открытие уровней ботов")
struct BotUnlockTests {

    @Test("Без побед открыт только первый уровень")
    func withoutWins() {
        let progress = BotProgress()

        #expect(progress.isUnlocked(levelIndex: 0))
        for level in BotCatalogue.levels.dropFirst() {
            #expect(!progress.isUnlocked(levelIndex: level.index), "уровень \(level.index)")
        }
    }

    @Test("Чистые победы на уровне открывают только следующий")
    func cleanWinsUnlockNextLevel() throws {
        let first = try #require(BotCatalogue.level(at: 0))
        var progress = BotProgress()

        for bot in first.bots.prefix(first.cleanWinsToUnlock) {
            progress.record(botID: bot.id, stars: 5)
        }

        #expect(progress.isUnlocked(levelIndex: 1))
        #expect(!progress.isUnlocked(levelIndex: 2))
    }
}
