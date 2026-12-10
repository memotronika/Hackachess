//
//  BotGameRecorder.swift
//  BotsDomain
//

import Foundation

/// Запись партий с ботами в историю партий.
///
/// История — другая фича, поэтому режим ботов знает только этот протокол;
/// реализацию пишет приложение. Каждый ход идёт в историю сразу: по нему
/// в фоне запускается анализ, и к концу партии отчёт почти готов.
public protocol BotGameRecorder: Sendable {

    /// Ход сделан или взят назад — партия идёт
    func gameChanged(_ snapshot: BotGameSnapshot, bot: Bot) async

    /// Партия закончилась: мат, ничья или сдача (сдача — поражение)
    func gameFinished(_ snapshot: BotGameSnapshot, bot: Bot, outcome: BotGameOutcome) async

    /// Начата новая партия, а эта так и не доиграна
    func gameAbandoned(_ snapshot: BotGameSnapshot) async
}

/// Ничего не записывает: превью и тесты
public struct NoBotGameRecorder: BotGameRecorder {
    public init() {}
    public func gameChanged(_ snapshot: BotGameSnapshot, bot: Bot) async {}
    public func gameFinished(_ snapshot: BotGameSnapshot, bot: Bot, outcome: BotGameOutcome) async {}
    public func gameAbandoned(_ snapshot: BotGameSnapshot) async {}
}
