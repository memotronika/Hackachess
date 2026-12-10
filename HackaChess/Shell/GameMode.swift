//
//  GameMode.swift
//  HackaChess
//


import Foundation

enum GameMode: String, CaseIterable, Identifiable {
    case bots
    case blindfold
    case twoPlayers

    var id: String { rawValue }

    var isBlindfold: Bool { self == .blindfold }

    var title: String {
        switch self {
        case .bots: AppL10n.modeBots.localized
        case .blindfold: AppL10n.modeBlindfold.localized
        case .twoPlayers: AppL10n.modeTwoPlayers.localized
        }
    }

    var subtitle: String {
        switch self {
        case .bots: AppL10n.modeBotsSubtitle.localized
        case .blindfold: AppL10n.modeBlindfoldSubtitle.localized
        case .twoPlayers: AppL10n.modeTwoPlayersSubtitle.localized
        }
    }

    var icon: String {
        switch self {
        case .bots: "cpu"
        case .blindfold: "eye.slash"
        case .twoPlayers: "person.2"
        }
    }
}
