//
//  BotProgressStore.swift
//  BotsDomain
//

import Foundation

/// Звёзды и незаконченная партия. Реализация — в BotsData.
public protocol BotProgressStore: Sendable {
    func progress() async -> BotProgress
    func record(botID: String, stars: Int) async

    func activeGame() async -> BotGameSnapshot?
    func setActiveGame(_ snapshot: BotGameSnapshot?) async
}
