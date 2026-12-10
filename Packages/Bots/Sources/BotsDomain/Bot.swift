//
//  Bot.swift
//  BotsDomain
//

import Foundation

/// Соперник-движок с фиксированными настройками.
///
/// Рейтинг здесь — обещание пользователю, а `style` — то, чем оно
/// выполняется. Пока это соответствие не измерено, числа стиля считайте
/// черновиком: все они собраны в BotCatalogue, и менять их нужно там,
/// а не по месту использования.
public struct Bot: Identifiable, Hashable, Sendable {
    public let id: String

    /// Ключ имени. Само имя — строка интерфейса: его по этому ключу
    /// берёт из каталога строк BotsPresentation (`bot.name.<nameID>`).
    public let nameID: String

    public let elo: Int

    /// Как бот видит доску и ошибается (`ChooseBotMove`)
    public let style: BotStyle

    /// Пауза перед ходом, не меньше которой бот «думает». На силу не
    /// влияет: ход выбирается по `style`, пауза — для правдоподобия.
    public let thinkTime: Duration

    /// Индекс уровня, которому принадлежит бот
    public let levelIndex: Int

    public init(
        id: String,
        nameID: String,
        elo: Int,
        style: BotStyle,
        thinkTime: Duration,
        levelIndex: Int
    ) {
        self.id = id
        self.nameID = nameID
        self.elo = elo
        self.style = style
        self.thinkTime = thinkTime
        self.levelIndex = levelIndex
    }

    /// Бот со свободно выбранной силой. Вне уровней, звёзд не даёт.
    public var isCustom: Bool { levelIndex < 0 }

    /// Соперник, которого собрал сам пользователь ползунком.
    ///
    /// Не входит ни в один уровень и не участвует в разблокировке:
    /// иначе уровни открывались бы выкруткой ползунка на минимум.
    public static func custom(elo: Int) -> Bot {
        let rating = BotStrengthScale.clampElo(elo)
        return Bot(
            id: "custom",
            nameID: "custom",
            elo: rating,
            style: BotStrengthScale.style(forElo: rating),
            thinkTime: BotStrengthScale.thinkTime(forElo: rating),
            levelIndex: -1
        )
    }
}

/// Группа ботов одного диапазона силы.
public struct BotLevel: Identifiable, Hashable, Sendable {
    public let index: Int
    public let eloRange: ClosedRange<Int>
    public let bots: [Bot]

    public var id: Int { index }

    /// Сколько ботов нужно пройти начисто, чтобы открыть следующий уровень
    public var cleanWinsToUnlock: Int {
        bots.count / 2 + 1
    }
}
