//
//  AppL10n.swift
//  HackaChess
//


import Foundation

/// Строки оболочки приложения. Ключи — в `Resources/Localizable.xcstrings`
/// (en, ru, uk, pt-BR, es-419). У каждого пакета свой каталог.
enum AppL10n: String, CaseIterable {
    case actionClose = "action.close"
    case modeBots = "mode.bots"
    case modeBotsSubtitle = "mode.bots.subtitle"
    case modeBlindfold = "mode.blindfold"
    case modeBlindfoldSubtitle = "mode.blindfold.subtitle"
    case modeTwoPlayers = "mode.twoPlayers"
    case modeTwoPlayersSubtitle = "mode.twoPlayers.subtitle"
    case twoTurnWhite = "two.turn.white"
    case twoTurnBlack = "two.turn.black"
    case twoCheckWhite = "two.check.white"
    case twoCheckBlack = "two.check.black"
    case twoWinWhite = "two.win.white"
    case twoWinBlack = "two.win.black"
    case twoDraw = "two.draw"
    case twoTakeBack = "two.takeBack"
    case twoNewGame = "two.newGame"
    case twoNewGameConfirm = "two.newGame.confirm"
    case twoKeepPlaying = "two.keepPlaying"
    case moreSettings = "more.settings"
    case moreThemes = "more.themes"
    case moreLanguage = "more.language"
    case moreAbout = "more.about"
    case moreLicenses = "more.licenses"
    case languageAuto = "language.auto"
    case licensesTitle = "licenses.title"
    case licensesFooter = "licenses.footer"
    case licensesUsageEngine = "licenses.usage.engine"
    // Названия опций тем — `themes.<ось>.<id>`, см. `themeName`
    case themesTabColors = "themes.tab.colors"
    case themesTabPieces = "themes.tab.pieces"
    case themesTabCoordinates = "themes.tab.coordinates"
    case themesTabArrows = "themes.tab.arrows"
    case themesArrowsOutline = "themes.arrows.outline"
    case themesArrowsColor = "themes.arrows.color"
    case themesColorsGreen = "themes.colors.green"
    case themesColorsWood = "themes.colors.wood"
    case themesColorsBlue = "themes.colors.blue"
    case themesColorsPurple = "themes.colors.purple"
    case themesPiecesClassic = "themes.pieces.classic"
    case themesPiecesMinimal = "themes.pieces.minimal"
    case themesPiecesCartoon = "themes.pieces.cartoon"
    case themesCoordinatesInside = "themes.coordinates.inside"
    case themesCoordinatesOutside = "themes.coordinates.outside"
    case themesCoordinatesNone = "themes.coordinates.none"

    /// Название опции темы по префиксу оси и id; без перевода — сам id
    static func themeName(prefix: String, id: String) -> String {
        AppL10n(rawValue: prefix + id)?.localized ?? id
    }

    var localized: String {
        Bundle.main.localizedString(forKey: rawValue, value: nil, table: nil)
    }
}
