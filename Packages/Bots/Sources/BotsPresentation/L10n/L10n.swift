//
//  L10n.swift
//  BotsPresentation
//

import Foundation
import BotsDomain

/// Все строки интерфейса режима ботов. Ключи — в `Resources/Localizable.xcstrings`
/// (en, ru, uk, pt-BR, es-419).
///
/// Использование: `L10n.botsTitle.localized`, для ключей с аргументами —
/// `L10n.botRating.localized(with: …)`. Имена ботов — `L10n.name(of:)`.
enum L10n: String, CaseIterable {
    // Общее
    case botsTitle = "bots.title"
    case actionClose = "action.close"
    case actionPlay = "action.play"

    // Список ботов
    case pickerCustomTitle = "picker.custom.title"
    case pickerCustomSubtitle = "picker.custom.subtitle"
    case pickerCustomFooter = "picker.custom.footer"
    /// `%1$@` — номер уровня, `%2$@` — диапазон рейтинга
    case pickerLevelHeader = "picker.level.header"
    case pickerLockedTitle = "picker.locked.title"
    /// `%1$@` — сколько пройдено, `%2$@` — сколько нужно
    case pickerLockedProgress = "picker.locked.progress"
    case pickerResumeTitle = "picker.resume.title"
    /// `%1$@` — имя бота, `%2$@` — число ходов
    case pickerResumeSubtitle = "picker.resume.subtitle"

    // Карточки
    /// `%@` — рейтинг
    case botRating = "bot.rating"
    case sideTitle = "side.title"
    case sideWhite = "side.white"
    case sideBlack = "side.black"
    case sideRandom = "side.random"
    case cardReplaceWarning = "card.replaceWarning"
    case customApproximate = "custom.approximate"
    case customUncalibrated = "custom.uncalibrated"

    // Партия
    case gameEngineUnavailable = "game.engineUnavailable"
    case gameErrorEngineStart = "game.error.engineStart"
    case gameErrorEngineMove = "game.error.engineMove"
    case statusPreparing = "status.preparing"
    /// `%@` — имя бота
    case statusBotThinking = "status.botThinking"
    case statusYourMove = "status.yourMove"
    case statusFinished = "status.finished"
    case actionHint = "action.hint"
    case actionTakeBack = "action.takeBack"
    case actionResign = "action.resign"
    case actionArrows = "action.arrows"
    case statusDrawingArrows = "status.drawingArrows"
    case resignConfirm = "resign.confirm"
    case actionKeepPlaying = "action.keepPlaying"

    // Вслепую
    case blindfoldTitle = "blindfold.title"
    case blindfoldInputPlaceholder = "blindfold.input.placeholder"
    case blindfoldActionMove = "blindfold.action.move"
    case blindfoldActionPeek = "blindfold.action.peek"
    case blindfoldActionDelete = "blindfold.action.delete"
    case blindfoldEmpty = "blindfold.empty"
    /// `%@` — ход соперника в записи
    case blindfoldStatusOpponentMoved = "blindfold.status.opponentMoved"
    case blindfoldErrorUnrecognized = "blindfold.error.unrecognized"
    case blindfoldErrorIllegal = "blindfold.error.illegal"
    case blindfoldErrorAmbiguous = "blindfold.error.ambiguous"
    case blindfoldErrorPromotion = "blindfold.error.promotion"
    case blindfoldActions = "blindfold.actions"

    // Итог
    case resultWon = "result.won"
    case resultLost = "result.lost"
    case resultDraw = "result.draw"
    case resultBackToBots = "result.backToBots"

    // Доступность
    /// `%@` — число звёзд
    case a11yStars = "a11y.stars"
    case a11yHintHint = "a11y.hint.hint"
    case a11yHintTakeBack = "a11y.hint.takeBack"
    case a11ySlider = "a11y.slider"

    static var bundle: Bundle { .module }

    var localized: String {
        Self.bundle.localizedString(forKey: rawValue, value: nil, table: nil)
    }

    /// Для ключей с `%@`. Аргументы — уже отформатированные строки,
    /// поэтому числа и даты форматируются по локали в одном месте.
    func localized(with arguments: String...) -> String {
        String(format: localized, locale: .current, arguments: arguments)
    }

    /// Имя бота. Ключ `bot.name.<nameID>`: латиница для en/pt/es,
    /// кириллица для ru/uk.
    static func name(of bot: Bot) -> String {
        bundle.localizedString(forKey: "bot.name.\(bot.nameID)", value: bot.nameID, table: nil)
    }

    /// Ключи имён всех ботов каталога — для проверки полноты каталога строк.
    static var botNameKeys: [String] {
        (BotCatalogue.all + [Bot.custom(elo: BotStrengthScale.minimumElo)]).map { "bot.name.\($0.nameID)" }
    }
}
