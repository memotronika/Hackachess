//
//  BoardObject.swift
//  ChessUI
//

import SwiftUI
import ChessCore

/// То, что стоит на клетке, но не фигура и не часть партии: цель, которую
/// надо взять, или препятствие. Фигур из `ChessCore` это не касается —
/// объекты живут только в презентации, ход по ним правилами не проверяется:
/// клетки с препятствием фича просто не отдаёт в `legalTargets`.
public enum BoardObject: Sendable, Hashable {
    /// Звезда — цель упражнения. Исчезает, когда её взяли.
    case star

    /// Уточка — теоретическое препятствие. На её клетку нельзя встать;
    /// проходят ли через неё дальнобойные фигуры, решает фича (в «Ходах фигур» — нет,
    /// а конь перепрыгивает).
    case duck

    /// Атакованная клетка — абстракция: клетку кто-то бьёт, но кто — не показано.
    /// Красная заливка клетки, под фигурами. Что она запрещает, решает фича.
    case attackedSquare

    /// Клетка бессмертия — фигура на ней бессмертна. Заливка цветом щита, под фигурами.
    case immortalSquare
}

/// Цвета абстракций на доске
public enum BoardObjectColors {
    /// Цвет щита (из `shield.svg`)
    public static let shield = Color(red: 0x1F / 255, green: 0xC3 / 255, blue: 0xA4 / 255)
    public static let attacked = Color(red: 0.92, green: 0.2, blue: 0.2)
}

/// Рисует объект клетки. Звезда — системный символ, уточка — `duck` из ассетов.
struct BoardObjectView: View {
    let object: BoardObject
    let squareSize: CGFloat

    var body: some View {
        switch object {
        case .star:
            Image(systemName: "star.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.2))
                .shadow(color: .black.opacity(0.35), radius: squareSize * 0.04, y: squareSize * 0.03)
                .frame(width: squareSize * 0.62, height: squareSize * 0.62)
        case .duck:
            Image("duck", bundle: .module)
                .resizable()
                .scaledToFit()
                .frame(width: squareSize * 0.84, height: squareSize * 0.84)
        case .attackedSquare:
            Rectangle()
                .fill(BoardObjectColors.attacked.opacity(0.5))
                .frame(width: squareSize, height: squareSize)
        case .immortalSquare:
            Rectangle()
                .fill(BoardObjectColors.shield.opacity(0.55))
                .frame(width: squareSize, height: squareSize)
        }
    }
}
