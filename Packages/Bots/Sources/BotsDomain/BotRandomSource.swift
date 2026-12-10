//
//  BotRandomSource.swift
//  BotsDomain
//

import Foundation

/// Источник случайности для решений бота. Протокол — чтобы тесты
/// могли задать исход каждого броска.
public protocol BotRandomSource: Sendable {
    /// true с вероятностью `probability` (0...1)
    func chance(_ probability: Double) -> Bool
    /// Индекс в 0..<count, count > 0
    func index(below count: Int) -> Int
}

/// Обычная системная случайность
public struct SystemBotRandomSource: BotRandomSource {
    public init() {}

    public func chance(_ probability: Double) -> Bool {
        guard probability > 0 else { return false }
        guard probability < 1 else { return true }
        return Double.random(in: 0..<1) < probability
    }

    public func index(below count: Int) -> Int {
        Int.random(in: 0..<max(1, count))
    }
}
