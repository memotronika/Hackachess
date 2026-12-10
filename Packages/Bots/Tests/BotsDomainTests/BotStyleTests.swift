//
//  BotStyleTests.swift
//  BotsDomainTests
//

import Testing
@testable import BotsDomain

@Suite("Стиль бота")
struct BotStyleTests {

    @Test("Середина между опорами — середина по каждому признаку")
    func interpolation() {
        let low = BotStyle(sightDepth: 2, randomMoveChance: 0.4, trapChance: 0.6, choiceMargin: 100)
        let high = BotStyle(sightDepth: 4, randomMoveChance: 0.0, trapChance: 0.2, choiceMargin: 20)

        let middle = BotStyle.interpolated(from: low, to: high, fraction: 0.5)

        #expect(middle.sightDepth == 3)
        #expect(abs(middle.randomMoveChance - 0.2) < 1e-9)
        #expect(abs(middle.trapChance - 0.4) < 1e-9)
        #expect(middle.choiceMargin == 60)
    }

    @Test("Края интерполяции — сами опоры")
    func interpolationEdges() {
        let low = BotStyle(sightDepth: 1, randomMoveChance: 0.6, trapChance: 0.85, choiceMargin: 250)
        let high = BotStyle(sightDepth: 2, randomMoveChance: 0.5, trapChance: 0.8, choiceMargin: 200)

        #expect(BotStyle.interpolated(from: low, to: high, fraction: 0) == low)
        #expect(BotStyle.interpolated(from: low, to: high, fraction: 1) == high)
        #expect(BotStyle.interpolated(from: low, to: high, fraction: 7) == high)
    }

    @Test("Стиль не выходит за допустимые значения")
    func styleClamps() {
        let style = BotStyle(sightDepth: 0, randomMoveChance: 2, trapChance: -1, choiceMargin: -5)

        #expect(style.sightDepth == 1)
        #expect(style.randomMoveChance == 1)
        #expect(style.trapChance == 0)
        #expect(style.choiceMargin == 0)
    }
}
