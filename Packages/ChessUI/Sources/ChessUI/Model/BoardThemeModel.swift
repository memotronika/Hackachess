//
//  BoardTheme.swift
//  ChessUI
//
//  Created by Anton Angel on 29/08/2026.
//

import SwiftUI

/// Пара цветов клеток. Одна из трёх осей темы (цвета, фигуры, координаты).
public struct BoardColors: Identifiable, Equatable, Sendable {
    public let id: String
    public let lightSquare: Color
    public let darkSquare: Color

    public init(id: String, lightSquare: Color, darkSquare: Color) {
        self.id = id
        self.lightSquare = lightSquare
        self.darkSquare = darkSquare
    }

    /// Стандартная
    public static let green = BoardColors(
        id: "green",
        lightSquare: Color(red: 0.93, green: 0.93, blue: 0.82),
        darkSquare: Color(red: 0.46, green: 0.59, blue: 0.34)
    )

    public static let wood = BoardColors(
        id: "wood",
        lightSquare: Color(red: 0.94, green: 0.85, blue: 0.71),
        darkSquare: Color(red: 0.71, green: 0.53, blue: 0.39)
    )

    public static let blue = BoardColors(
        id: "blue",
        lightSquare: Color(red: 0.87, green: 0.89, blue: 0.91),
        darkSquare: Color(red: 0.55, green: 0.64, blue: 0.72)
    )

    public static let purple = BoardColors(
        id: "purple",
        lightSquare: Color(red: 0.92, green: 0.89, blue: 0.95),
        darkSquare: Color(red: 0.53, green: 0.45, blue: 0.70)
    )

    /// Порядок — как в списке на экране «Темы»
    public static let all: [BoardColors] = [.green, .wood, .blue, .purple]
}

/// Набор фигур. `id` — префикс имён картинок в каталоге ассетов
/// (`<id>-white-knight`, `<id>-black-pawn` и т. д.).
public struct PieceSet: Identifiable, Equatable, Sendable {
    public let id: String

    public init(id: String) {
        self.id = id
    }

    /// Стандартный
    public static let classic = PieceSet(id: "classic")
    public static let minimal = PieceSet(id: "minimal")
    public static let cartoon = PieceSet(id: "cartoon")

    public static let all: [PieceSet] = [.classic, .minimal, .cartoon]
}

/// Цвет стрелок по умолчанию — прежний зелёный лучшего хода.
/// Свой цвет пользователь выбирает системным пикером (без пресетов).
public enum ArrowColorDefaults {
    public static let color = Color(red: 0.36, green: 0.66, blue: 0.24)
}

public enum CoordinateStyle: String, CaseIterable, Equatable, Sendable {
    case none
    case inside
    case outside
}

public struct BoardTheme: Identifiable, Equatable, Sendable {
    
    public let id: String
    public let name: String

    public let lightSquare: Color
    public let darkSquare: Color

    public let selectionColor: Color
    public let moveHintColor: Color
    public let lastMoveColor: Color

    public let pieceSet: String        // префикс набора фигур
    public var coordinates: CoordinateStyle

    /// Цвет ручных стрелок и стрелок лучшего хода
    public let arrowColor: Color
    /// Тёмная обводка у всех стрелок
    public let arrowOutline: Bool

    public init(
        id: String,
        name: String,
        lightSquare: Color,
        darkSquare: Color,
        selectionColor: Color = .yellow.opacity(0.45),
        moveHintColor: Color = .black.opacity(0.25),
        lastMoveColor: Color = .yellow.opacity(0.25),
        pieceSet: String,
        coordinates: CoordinateStyle = .inside,
        arrowColor: Color = ArrowColorDefaults.color,
        arrowOutline: Bool = false
    ) {
        self.id = id
        self.name = name
        self.lightSquare = lightSquare
        self.darkSquare = darkSquare
        self.selectionColor = selectionColor
        self.moveHintColor = moveHintColor
        self.lastMoveColor = lastMoveColor
        self.pieceSet = pieceSet
        self.coordinates = coordinates
        self.arrowColor = arrowColor
        self.arrowOutline = arrowOutline
    }

    /// Тема из трёх независимых выборов пользователя
    public init(
        colors: BoardColors,
        pieces: PieceSet,
        coordinates: CoordinateStyle = .inside,
        arrowColor: Color = ArrowColorDefaults.color,
        arrowOutline: Bool = false
    ) {
        self.init(
            id: "\(colors.id)/\(pieces.id)",
            name: colors.id,
            lightSquare: colors.lightSquare,
            darkSquare: colors.darkSquare,
            pieceSet: pieces.id,
            coordinates: coordinates,
            arrowColor: arrowColor,
            arrowOutline: arrowOutline
        )
    }
}

extension BoardTheme {
    public static let green = BoardTheme(colors: .green, pieces: .classic)
    public static let blue = BoardTheme(colors: .blue, pieces: .classic)
    public static let wood = BoardTheme(colors: .wood, pieces: .classic)

    public static let all: [BoardTheme] = [.green, .blue, .wood]
}

private struct BoardThemeKey:  EnvironmentKey {
    static let defaultValue: BoardTheme = .green
}

extension EnvironmentValues {
    public var boardTheme: BoardTheme {
        get { self[BoardThemeKey.self] }
        set { self[BoardThemeKey.self] = newValue }
    }
}
