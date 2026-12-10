//
//  BotDisplayName.swift
//  BotsPresentation
//

import Foundation
import BotsDomain

/// Имя бота для чужих экранов (история партий): имена — строки интерфейса
/// этого пакета, и наружу они выходят только так.
public enum BotDisplayName {

    /// Имя по идентификатору; свободный соперник — по рейтингу.
    /// nil — такого бота в каталоге больше нет.
    public static func name(botID: String, customElo: Int?) -> String? {
        let bot = customElo.map { Bot.custom(elo: $0) } ?? BotCatalogue.bot(id: botID)
        return bot.map(L10n.name(of:))
    }
}
