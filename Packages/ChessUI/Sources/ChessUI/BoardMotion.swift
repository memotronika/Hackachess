//
//  BoardMotion.swift
//  ChessUI
//

import SwiftUI

/// Единые тайминги движения на доске. Все экраны берут их отсюда,
/// чтобы ход фигуры выглядел одинаково везде.
public enum BoardMotion {
    /// Длительность хода фигуры, секунды. Подбиралась по ощущению, не по стандарту.
    public static let moveDuration: Double = 0.22

    /// Кривая хода: быстрый старт и мягкая остановка на клетке.
    public static var moveAnimation: Animation { .easeOut(duration: moveDuration) }

    /// Быстрое появление и исчезновение подсветки по касанию (выбор клетки, точки ходов).
    public static var quickFade: Animation { .easeOut(duration: 0.1) }

    /// Подсветка последнего хода проявляется к моменту, когда фигура почти доехала,
    /// а не до начала движения.
    public static var arrivalFade: Animation {
        .easeOut(duration: 0.12).delay(moveDuration * 0.6)
    }

    /// Стрелка прорисовывается от фигуры к клетке
    public static var arrowDraw: Animation { .easeOut(duration: 0.28) }

    /// Стрелки и пилюли гаснут, а не пропадают
    public static var arrowFade: Animation { .easeOut(duration: 0.18) }

    /// Пауза после того, как фигура доехала, перед значком хода
    public static let badgeSettle: Double = 0.05

    /// Значок хода выпрыгивает пружиной
    public static var badgePop: Animation { .spring(response: 0.32, dampingFraction: 0.55) }

    /// Та же длительность для таймеров фич (например, ответ соперника).
    public static var moveDurationValue: Duration { .seconds(moveDuration) }
}
