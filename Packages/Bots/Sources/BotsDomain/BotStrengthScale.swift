//
//  BotStrengthScale.swift
//  BotsDomain
//

import Foundation

/// Перевод рейтинга в стиль игры бота (`BotStyle`).
///
/// Нужен боту со свободной настройкой: там рейтинг задаётся ползунком.
/// У ботов каталога стиль свой, между ними — по прямой, за краями
/// каталога — две опоры: почти случайная игра внизу и полная сила наверху.
///
/// ЧИСЛА ПРЕДВАРИТЕЛЬНЫЕ — ровно те же, что у обычных ботов, со всеми их
/// оговорками. Поэтому на экране рейтинг подписан как приблизительный.
public enum BotStrengthScale {

    public static let minimumElo = 100
    public static let maximumElo = 3400

    /// Нижняя опора стиля: больше половины ходов наугад
    static let weakestStyle = BotStyle(sightDepth: 1, randomMoveChance: 0.6, trapChance: 0.85, choiceMargin: 250)

    /// Верхняя опора стиля: смотрит глубоко и не ошибается нарочно.
    /// Глубина умеренная: поиск идёт до неё без лимита времени.
    static let strongestStyle = BotStyle(sightDepth: 12, randomMoveChance: 0, trapChance: 0, choiceMargin: 0)

    /// Опоры стиля: края шкалы и боты каталога. Между ними — прямая.
    private static let styleAnchors: [(elo: Int, style: BotStyle)] = {
        var points: [(elo: Int, style: BotStyle)] = [(minimumElo, weakestStyle)]
        points += BotCatalogue.all.map { (elo: $0.elo, style: $0.style) }
        points.append((maximumElo, strongestStyle))
        return points.sorted { $0.elo < $1.elo }
    }()

    /// Стиль бота с рейтингом `elo`: у ботов каталога — их собственный,
    /// между ними — по прямой
    public static func style(forElo elo: Int) -> BotStyle {
        let target = clampElo(elo)

        guard let upperIndex = styleAnchors.firstIndex(where: { $0.elo >= target }) else {
            return strongestStyle
        }
        guard upperIndex > 0 else { return styleAnchors[0].style }

        let lower = styleAnchors[upperIndex - 1]
        let upper = styleAnchors[upperIndex]
        // ровно на опоре — её стиль как есть, без округлений дробей
        guard upper.elo > lower.elo, target < upper.elo else { return upper.style }

        let fraction = Double(target - lower.elo) / Double(upper.elo - lower.elo)
        return .interpolated(from: lower.style, to: upper.style, fraction: fraction)
    }

    /// Пауза перед ходом свободного бота. На силу не влияет.
    public static func thinkTime(forElo elo: Int) -> Duration {
        let target = clampElo(elo)
        switch target {
        case ..<700:   return .milliseconds(200)
        case ..<1000:  return .milliseconds(300)
        case ..<1400:  return .milliseconds(500)
        case ..<1800:  return .milliseconds(900)
        case ..<2400:  return .milliseconds(1400)
        default:       return .milliseconds(2000)
        }
    }

    public static func clampElo(_ elo: Int) -> Int {
        min(max(elo, minimumElo), maximumElo)
    }
}
