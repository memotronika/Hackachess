//
//  BotStrengthScaleTests.swift
//  BotsDomainTests
//

import Testing
@testable import BotsDomain

@Suite("Стиль бота по рейтингу")
struct BotStrengthScaleTests {

    @Test("Бот каталога и свободный бот того же рейтинга играют одинаково")
    func catalogueBotsAreAnchors() {
        for bot in BotCatalogue.all {
            #expect(BotStrengthScale.style(forElo: bot.elo) == bot.style, "\(bot.id)")
            #expect(Bot.custom(elo: bot.elo).style == bot.style, "\(bot.id)")
        }
    }

    @Test("Края шкалы — крайние опоры, за краями — они же")
    func edges() {
        #expect(BotStrengthScale.style(forElo: 0) == BotStrengthScale.weakestStyle)
        #expect(BotStrengthScale.style(forElo: 100) == BotStrengthScale.weakestStyle)
        #expect(BotStrengthScale.style(forElo: 3400) == BotStrengthScale.strongestStyle)
        #expect(BotStrengthScale.style(forElo: 5000) == BotStrengthScale.strongestStyle)
    }

    @Test("С ростом рейтинга бот не становится слабее ни по одному признаку")
    func monotonic() {
        var previous = BotStrengthScale.style(forElo: BotStrengthScale.minimumElo)
        for elo in stride(from: BotStrengthScale.minimumElo, through: BotStrengthScale.maximumElo, by: 25) {
            let style = BotStrengthScale.style(forElo: elo)
            #expect(style.sightDepth >= previous.sightDepth, "глубина на \(elo)")
            #expect(style.randomMoveChance <= previous.randomMoveChance, "случайные ходы на \(elo)")
            #expect(style.trapChance <= previous.trapChance, "ловушки на \(elo)")
            #expect(style.choiceMargin <= previous.choiceMargin, "разброс на \(elo)")
            previous = style
        }
    }
}
