//
//  BotProgress.swift
//  BotsDomain
//

import Foundation
import ChessCore

/// Чего пользователь добился в режиме ботов.
///
/// Открытые уровни не храним — они выводятся из звёзд. Хранить и то и
/// другое значит однажды их рассинхронизировать.
public struct BotProgress: Codable, Sendable, Equatable {

    /// Лучший результат по каждому боту, 0...5
    public private(set) var stars: [String: Int]

    public init(stars: [String: Int] = [:]) {
        self.stars = stars
    }

    public func stars(for botID: String) -> Int {
        stars[botID] ?? 0
    }

    /// Результат записывается, только если он лучше прежнего:
    /// переигровка не должна отбирать уже заработанное.
    public mutating func record(botID: String, stars value: Int) {
        if value > stars(for: botID) {
            stars[botID] = value
        }
    }

    /// Первый уровень открыт всегда, каждый следующий — по чистым победам
    /// на предыдущем.
    public func isUnlocked(levelIndex: Int) -> Bool {
        guard levelIndex > 0 else { return true }
        guard let previous = BotCatalogue.level(at: levelIndex - 1) else { return false }
        return cleanWins(in: previous) >= previous.cleanWinsToUnlock
    }

    /// Сколько ботов уровня пройдено на пять звёзд
    public func cleanWins(in level: BotLevel) -> Int {
        level.bots.count { stars(for: $0.id) == 5 }
    }
}

/// Незаконченная партия. Одновременно может быть только одна —
/// начало новой молча стирает прежнюю.
public struct BotGameSnapshot: Codable, Sendable, Equatable {
    /// Идентификатор партии — по нему её узнаёт история партий.
    /// В записях до появления истории его нет: тогда он создаётся при чтении
    /// и закрепляется следующим сохранением.
    public let id: UUID
    /// Когда начата. В старых записях нет — время чтения.
    public let startedAt: Date
    public let botID: String
    public let userIsWhite: Bool

    /// Рейтинг свободного соперника. У обычных ботов nil — их можно
    /// найти в каталоге по идентификатору, а свободного нужно собрать
    /// заново, иначе отложенная партия продолжится не с тем соперником.
    public let customElo: Int?

    /// Сыгранные ходы в нотации UCI, от начальной позиции
    public var moves: [String]

    public var hintsUsed: Int
    public var takebacksUsed: Int

    public init(
        id: UUID = UUID(),
        startedAt: Date = .now,
        botID: String,
        userIsWhite: Bool,
        customElo: Int? = nil,
        moves: [String] = [],
        hintsUsed: Int = 0,
        takebacksUsed: Int = 0
    ) {
        self.id = id
        self.startedAt = startedAt
        self.botID = botID
        self.userIsWhite = userIsWhite
        self.customElo = customElo
        self.moves = moves
        self.hintsUsed = hintsUsed
        self.takebacksUsed = takebacksUsed
    }

    private enum CodingKeys: String, CodingKey {
        case id, startedAt, botID, userIsWhite, customElo, moves, hintsUsed, takebacksUsed
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        startedAt = try container.decodeIfPresent(Date.self, forKey: .startedAt) ?? .now
        botID = try container.decode(String.self, forKey: .botID)
        userIsWhite = try container.decode(Bool.self, forKey: .userIsWhite)
        customElo = try container.decodeIfPresent(Int.self, forKey: .customElo)
        moves = try container.decode([String].self, forKey: .moves)
        hintsUsed = try container.decode(Int.self, forKey: .hintsUsed)
        takebacksUsed = try container.decode(Int.self, forKey: .takebacksUsed)
    }

    /// Пять за победу, по звезде за каждую подсказку и возврат хода,
    /// но не ниже одной.
    public var starsIfWon: Int {
        max(1, 5 - hintsUsed - takebacksUsed)
    }
}

extension BotGameSnapshot {

    /// Новая партия против бота. Для свободного соперника запоминается
    /// рейтинг: без него отложенную партию не с кем будет продолжить.
    public static func new(bot: Bot, userIsWhite: Bool) -> BotGameSnapshot {
        BotGameSnapshot(
            botID: bot.id,
            userIsWhite: userIsWhite,
            customElo: bot.isCustom ? bot.elo : nil
        )
    }

    /// Ходы партии как значения, а не строки хранения
    public var uciMoves: [UCIMove] {
        moves.compactMap(UCIMove.init)
    }
}
