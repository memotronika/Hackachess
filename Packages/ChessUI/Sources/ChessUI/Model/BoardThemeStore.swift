//
//  BoardThemeStore.swift
//  ChessUI
//

import SwiftUI
import UIKit
import Observation

/// Выбор пользователя по трём осям темы доски. Хранится только на устройстве
/// (UserDefaults), в облако не синхронизируется.
@MainActor
@Observable
public final class BoardThemeStore {

    public private(set) var colors: BoardColors
    public private(set) var pieces: PieceSet
    public private(set) var coordinates: CoordinateStyle
    public private(set) var arrowColor: Color
    public private(set) var arrowOutline: Bool

    @ObservationIgnored private let defaults: UserDefaults

    private enum Key {
        static let colors = "boardTheme.colors"
        static let pieces = "boardTheme.pieces"
        static let coordinates = "boardTheme.coordinates"
        /// [r, g, b] в sRGB, 0…1
        static let arrowColor = "boardTheme.arrowColor"
        static let arrowOutline = "boardTheme.arrowOutline"
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        colors = BoardColors.all.first { $0.id == defaults.string(forKey: Key.colors) } ?? .green
        pieces = PieceSet.all.first { $0.id == defaults.string(forKey: Key.pieces) } ?? .classic
        coordinates = defaults.string(forKey: Key.coordinates).flatMap(CoordinateStyle.init(rawValue:)) ?? .inside
        if let rgb = defaults.array(forKey: Key.arrowColor) as? [Double], rgb.count == 3 {
            arrowColor = Color(.sRGB, red: rgb[0], green: rgb[1], blue: rgb[2])
        } else {
            arrowColor = ArrowColorDefaults.color
        }
        arrowOutline = defaults.bool(forKey: Key.arrowOutline)
    }

    /// Итоговая тема; кладётся в `\.boardTheme` в корне приложения
    public var theme: BoardTheme {
        BoardTheme(colors: colors, pieces: pieces, coordinates: coordinates,
                   arrowColor: arrowColor, arrowOutline: arrowOutline)
    }

    public func select(colors: BoardColors) {
        self.colors = colors
        defaults.set(colors.id, forKey: Key.colors)
    }

    public func select(pieces: PieceSet) {
        self.pieces = pieces
        defaults.set(pieces.id, forKey: Key.pieces)
    }

    public func select(coordinates: CoordinateStyle) {
        self.coordinates = coordinates
        defaults.set(coordinates.rawValue, forKey: Key.coordinates)
    }

    /// Прозрачность отбрасывается: стрелки рисуются со своей
    public func setArrowColor(_ color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        let rgb = [r, g, b].map { min(max(Double($0), 0), 1) }
        arrowColor = Color(.sRGB, red: rgb[0], green: rgb[1], blue: rgb[2])
        defaults.set(rgb, forKey: Key.arrowColor)
    }

    public func setArrowOutline(_ isOn: Bool) {
        arrowOutline = isOn
        defaults.set(isOn, forKey: Key.arrowOutline)
    }
}
