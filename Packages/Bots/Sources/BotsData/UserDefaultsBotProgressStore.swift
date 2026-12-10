//
//  UserDefaultsBotProgressStore.swift
//  BotsData
//

import Foundation
import OSLog
import BotsDomain

private let logger = Logger(subsystem: "HackaChess", category: "Bots")

/// Хранилище на UserDefaults.
///
/// Данных тут немного — тридцать чисел и одна незаконченная партия, —
/// поэтому отдельная база не нужна. Протокол выше оставлен ради облачной
/// синхронизации: по спецификации звёзды и открытые уровни уходят в облако.
public actor UserDefaultsBotProgressStore: BotProgressStore {

    private let defaults: UserDefaults
    private let progressKey = "bots.progress"
    private let activeGameKey: String

    /// `activeGameKey` — свой ключ для отдельной отложенной партии
    /// (партии вслепую не должны стирать партию на доске).
    public init(defaults: UserDefaults = .standard, activeGameKey: String = "bots.activeGame") {
        self.defaults = defaults
        self.activeGameKey = activeGameKey
    }

    public func progress() async -> BotProgress {
        guard let data = defaults.data(forKey: progressKey) else { return BotProgress() }
        do {
            return try JSONDecoder().decode(BotProgress.self, from: data)
        } catch {
            // Испорченная запись не должна закрыть режим: начинаем с нуля, но громко.
            logger.error("Bot progress is unreadable, starting over: \(error.localizedDescription, privacy: .public)")
            return BotProgress()
        }
    }

    public func record(botID: String, stars: Int) async {
        var current = await progress()
        current.record(botID: botID, stars: stars)
        do {
            defaults.set(try JSONEncoder().encode(current), forKey: progressKey)
        } catch {
            logger.error("Bot progress was not saved: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func activeGame() async -> BotGameSnapshot? {
        guard let data = defaults.data(forKey: activeGameKey) else { return nil }
        do {
            let snapshot = try JSONDecoder().decode(BotGameSnapshot.self, from: data)
            // запись до истории партий: закрепить созданный при чтении id,
            // иначе каждое чтение давало бы новую партию
            if !Self.hasID(data) {
                await setActiveGame(snapshot)
            }
            return snapshot
        } catch {
            logger.error("Unfinished bot game is unreadable, dropping it: \(error.localizedDescription, privacy: .public)")
            defaults.removeObject(forKey: activeGameKey)
            return nil
        }
    }

    private static func hasID(_ data: Data) -> Bool {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        return object?["id"] != nil
    }

    public func setActiveGame(_ snapshot: BotGameSnapshot?) async {
        guard let snapshot else {
            defaults.removeObject(forKey: activeGameKey)
            return
        }
        do {
            defaults.set(try JSONEncoder().encode(snapshot), forKey: activeGameKey)
        } catch {
            logger.error("Unfinished bot game was not saved: \(error.localizedDescription, privacy: .public)")
        }
    }
}
