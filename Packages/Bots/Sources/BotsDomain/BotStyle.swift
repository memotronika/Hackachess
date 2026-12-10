//
//  BotStyle.swift
//  BotsDomain
//

import Foundation

/// Как бот ошибается. Сила бота — это не урезанный движок, а набор
/// человеческих привычек:
///
/// - видит позицию на `sightDepth` полуходов вперёд и выбирает из того,
///   что видит, а не из того, что есть на самом деле;
/// - среди ходов, которые кажутся ему почти равными (разница не больше
///   `choiceMargin`), берёт любой, а не строго лучший;
/// - с вероятностью `trapChance` попадается на ловушку — ход, который
///   на его глубине выглядит хорошим, а при проверке глубже проигрывает;
/// - с вероятностью `randomMoveChance` делает случайный ход: так играют
///   совсем начинающие, которые ещё не видят даже висящих фигур.
///
/// Числа в каталоге — первая прикидка, их подбирают партиями.
public struct BotStyle: Hashable, Sendable {

    /// На сколько полуходов вперёд бот видит. Не меньше одного.
    public let sightDepth: Int

    /// Вероятность случайного хода, 0...1
    public let randomMoveChance: Double

    /// Вероятность попасться на ловушку, если она есть в позиции, 0...1
    public let trapChance: Double

    /// Ходы хуже лучшего не больше чем на столько сантипешек бот считает
    /// равноценными и выбирает из них наугад
    public let choiceMargin: Int

    public init(sightDepth: Int, randomMoveChance: Double, trapChance: Double, choiceMargin: Int) {
        self.sightDepth = max(1, sightDepth)
        self.randomMoveChance = min(max(randomMoveChance, 0), 1)
        self.trapChance = min(max(trapChance, 0), 1)
        self.choiceMargin = max(0, choiceMargin)
    }

    /// Ход, который на глубине бота хуже лучшего не больше чем на столько,
    /// кажется ему заманчивым — такие ходы проверяются на ловушку.
    /// Запас сверх `choiceMargin`: ловушка обычно выглядит чуть хуже
    /// лучшего хода, но всё ещё прилично.
    public var temptationMargin: Int { choiceMargin + 60 }

    /// Насколько глубже бот проверяет ход, чтобы понять, ловушка ли он.
    /// Проверка должна видеть дальше самого бота, иначе ловушек не найти.
    public var verifyDepth: Int { sightDepth + 4 }

    /// Стиль между двумя опорными: `fraction` 0 — `lower`, 1 — `upper`.
    /// Нужен боту со свободной силой.
    public static func interpolated(from lower: BotStyle, to upper: BotStyle, fraction: Double) -> BotStyle {
        let t = min(max(fraction, 0), 1)
        if t == 0 { return lower }
        if t == 1 { return upper }
        func mix(_ a: Double, _ b: Double) -> Double { a + (b - a) * t }
        return BotStyle(
            sightDepth: Int(mix(Double(lower.sightDepth), Double(upper.sightDepth)).rounded()),
            randomMoveChance: mix(lower.randomMoveChance, upper.randomMoveChance),
            trapChance: mix(lower.trapChance, upper.trapChance),
            choiceMargin: Int(mix(Double(lower.choiceMargin), Double(upper.choiceMargin)).rounded())
        )
    }
}
