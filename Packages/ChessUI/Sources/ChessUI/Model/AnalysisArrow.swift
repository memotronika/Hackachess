//
//  AnalysisArrow.swift
//  ChessUI
//

import SwiftUI
import ChessCore

/// Стрелка, которую рисует движок: предложенный ход с оценкой позиции
/// после него. Не путать с `BoardArrow` — тот рисует рукой пользователь.
public struct AnalysisArrow: Equatable, Identifiable, Sendable {
    public let from: Square
    public let to: Square

    /// Место хода среди предложенных: 1 — лучший
    public let rank: Int

    /// Подпись в пилюле посередине стрелки. nil — пилюли нет.
    public let label: String?

    /// Ход меняется — старая стрелка исчезает, новая появляется:
    /// плавного переезда нет, он выглядел бы как стрелка, которой
    /// нечем управлять.
    public var id: String { "\(rank)-\(from.algebraic)\(to.algebraic)" }

    /// Ранг для стрелки ошибочного хода: рисуется красной. Тренировки
    /// показывают ею неверный ход ученика рядом с зелёной стрелкой верного.
    public static let mistakeRank = 0

    public init(from: Square, to: Square, rank: Int, label: String? = nil) {
        self.from = from
        self.to = to
        self.rank = rank
        self.label = label
    }
}

enum AnalysisArrowStyle {
    /// Ранг 1 (лучший ход, подсказка, ход урока) — цвет из темы;
    /// ошибка и варианты — смысловые цвета, тема их не меняет.
    static func color(rank: Int, theme: BoardTheme) -> Color {
        switch rank {
        case AnalysisArrow.mistakeRank: Color(red: 0.84, green: 0.22, blue: 0.20).opacity(0.85)
        case 1: theme.arrowColor.opacity(0.85)
        default: Color(red: 0.25, green: 0.50, blue: 0.80).opacity(0.70)
        }
    }

    static func thicknessFactor(rank: Int) -> CGFloat {
        rank <= 1 ? 0.22 : 0.16
    }
}
