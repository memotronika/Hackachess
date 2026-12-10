//
//  BotCatalogue.swift
//  BotsDomain
//

import Foundation

/// Список соперников. Единственное место, где рейтинг связан с поведением
/// бота — менять силу нужно здесь.
///
/// Движок всегда считает в полную силу, а бот ошибается по-человечески
/// (подробно — `BotStyle` и `ChooseBotMove`):
/// - глубина — на сколько полуходов вперёд бот видит;
/// - случайный — доля совсем бездумных ходов, только у самых слабых;
/// - ловушка — как часто бот попадается на ход, который выглядит
///   хорошим, а на деле проигрывает;
/// - разброс — насколько хуже лучшего (в сантипешках) ход бот ещё
///   считает равноценным.
/// Пауза — сколько бот минимум «думает» над ходом; на силу не влияет.
///
/// ЧИСЛА ПРЕДВАРИТЕЛЬНЫЕ: первая прикидка, монотонная по рейтингу.
/// Подбирать партиями против ботов известной силы.
public enum BotCatalogue {

    public static let levels: [BotLevel] = [
        level(index: 0, range: 200...400, entries: [
            // идентификатор  Elo  пауза, мс  глубина случайный ловушка разброс
            // (идентификатор — он же ключ имени в каталоге строк)
            ("timka",         200,    200,     1,   0.50,   0.80,  200),
            ("mila",          250,    200,     1,   0.45,   0.75,  180),
            ("senya",         300,    200,     1,   0.40,   0.70,  160),
            ("nika",          350,    200,     1,   0.35,   0.65,  150),
            ("dyoma",         400,    200,     1,   0.30,   0.60,  140)
        ]),
        level(index: 1, range: 400...700, entries: [
            ("borya",         420,    250,     1,   0.25,   0.60,  130),
            ("lika",          490,    250,     1,   0.21,   0.55,  120),
            ("gosha",         560,    250,     1,   0.17,   0.50,  110),
            ("yuna",          630,    250,     1,   0.13,   0.45,  100),
            ("stas",          700,    250,     1,   0.10,   0.40,   90)
        ]),
        level(index: 2, range: 700...1000, entries: [
            ("rita",          760,    300,     2,   0.08,   0.38,   80),
            ("mark",          820,    300,     2,   0.06,   0.35,   75),
            ("nell",          880,    350,     2,   0.05,   0.33,   70),
            ("yura",          940,    350,     2,   0.04,   0.30,   65),
            ("asya",         1000,    400,     2,   0.03,   0.28,   60)
        ]),
        level(index: 3, range: 1000...1300, entries: [
            ("oleg",         1060,    450,     3,   0.02,   0.26,   55),
            ("dina",         1120,    500,     3,   0.02,   0.24,   50),
            ("pavel",        1180,    550,     3,   0.01,   0.22,   45),
            ("inga",         1240,    600,     3,   0.01,   0.20,   40),
            ("tomas",        1300,    650,     4,   0.00,   0.18,   35)
        ]),
        level(index: 4, range: 1300...1700, entries: [
            ("viktor",       1380,    750,     4,   0.00,   0.16,   32),
            ("nora",         1460,    850,     4,   0.00,   0.14,   28),
            ("ramil",        1540,    950,     5,   0.00,   0.12,   25),
            ("eva",          1620,   1050,     5,   0.00,   0.10,   22),
            ("denis",        1700,   1150,     5,   0.00,   0.09,   20)
        ]),
        level(index: 5, range: 1700...2000, entries: [
            ("artur",        1760,   1250,     6,   0.00,   0.08,   18),
            ("selina",       1820,   1350,     6,   0.00,   0.07,   16),
            ("igor",         1880,   1450,     7,   0.00,   0.06,   14),
            ("khan",         1940,   1550,     7,   0.00,   0.05,   12),
            ("marta",        2000,   1700,     8,   0.00,   0.04,   10)
        ])
    ]

    public static let all: [Bot] = levels.flatMap(\.bots)

    public static func bot(id: String) -> Bot? {
        all.first { $0.id == id }
    }

    public static func level(at index: Int) -> BotLevel? {
        levels.first { $0.index == index }
    }

    /// Восстанавливает соперника по отложенной партии.
    /// Свободного бота в каталоге нет — он собирается из сохранённого рейтинга.
    public static func bot(for snapshot: BotGameSnapshot) -> Bot? {
        if let elo = snapshot.customElo { return .custom(elo: elo) }
        return bot(id: snapshot.botID)
    }

    // MARK: - Сборка

    private static func level(
        index: Int,
        range: ClosedRange<Int>,
        entries: [(
            id: String,
            elo: Int,
            thinkMilliseconds: Int,
            sightDepth: Int,
            randomMoveChance: Double,
            trapChance: Double,
            choiceMargin: Int
        )]
    ) -> BotLevel {
        BotLevel(
            index: index,
            eloRange: range,
            bots: entries.map { entry in
                Bot(
                    id: "\(index)-\(entry.id)",
                    nameID: entry.id,
                    elo: entry.elo,
                    style: BotStyle(
                        sightDepth: entry.sightDepth,
                        randomMoveChance: entry.randomMoveChance,
                        trapChance: entry.trapChance,
                        choiceMargin: entry.choiceMargin
                    ),
                    thinkTime: .milliseconds(entry.thinkMilliseconds),
                    levelIndex: index
                )
            }
        )
    }
}
