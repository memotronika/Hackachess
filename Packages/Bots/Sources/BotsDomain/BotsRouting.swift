//
//  BotsRouting.swift
//  BotsDomain
//

import Foundation

/// Выходы режима ботов наружу. Только навигация: данные и сервисы фича
/// получает через зависимости. Реализацию (небольшой адаптер) пишет приложение.
@MainActor
public protocol BotsRouting: AnyObject {

    /// Пользователь закрывает режим ботов
    func closeBots()
}
