//
//  BoardBadge.swift
//  ChessUI
//

import SwiftUI
import ChessCore

/// Оценка сделанного хода — значок на клетке, куда он пришёл.
public enum BoardBadgeKind: String, Equatable, Sendable {
    case brilliant
    case best
    /// Ход не единственный хороший: рядом есть другие почти равные
    case star
    /// Чуть слабее лучшего, но потеря незаметна
    case excellent
    case good
    case inaccuracy
    case mistake
    /// Упущенная возможность: соперник ошибся, а ход этим не воспользовался
    case miss
    case blunder
    /// Книжный ход из базы дебютов
    case book
    /// Вынужденный: другого хода не было
    case forced

    /// Порядок строк в отчёте о партии
    public static let reportOrder: [BoardBadgeKind] = [
        .brilliant, .best, .star, .excellent, .good, .book, .forced,
        .inaccuracy, .mistake, .miss, .blunder,
    ]

    /// Название категории, как в отчёте. Строки — в `Resources/Localizable.xcstrings`.
    public var title: String {
        Bundle.module.localizedString(forKey: "badge.title.\(rawValue)", value: nil, table: nil)
    }

    /// Оценка фазы партии в одно слово
    public var phaseTitle: String {
        Bundle.module.localizedString(forKey: "badge.phase.\(rawValue)", value: nil, table: nil)
    }

    /// Имя SF Symbol, если значок рисуется иконкой, а не текстом.
    public var systemImage: String? {
        switch self {
        case .book:      return "book.fill"
        case .star:      return "star.fill"
        case .excellent: return "hand.thumbsup.fill"
        case .miss:      return "xmark"
        case .forced:    return "arrow.right"
        default:         return nil
        }
    }

    public var symbol: String {
        switch self {
        case .brilliant:  return "!!"
        case .best:       return "!"
        case .star:       return ""
        case .excellent:  return ""
        case .good:       return "✓"
        case .inaccuracy: return "?!"
        case .mistake:    return "?"
        case .miss:       return ""
        case .blunder:    return "??"
        case .book:       return ""
        case .forced:     return ""
        }
    }

    public var color: Color {
        switch self {
        case .brilliant:  return Color(red: 0.11, green: 0.73, blue: 0.70)
        case .best:       return Color(red: 0.36, green: 0.55, blue: 0.80)
        case .star:       return Color(red: 0.36, green: 0.66, blue: 0.24)
        case .excellent:  return Color(red: 0.42, green: 0.68, blue: 0.30)
        case .good:       return Color(red: 0.45, green: 0.70, blue: 0.45)
        case .inaccuracy: return Color(red: 0.93, green: 0.72, blue: 0.20)
        case .mistake:    return Color(red: 0.91, green: 0.53, blue: 0.16)
        case .miss:       return Color(red: 0.93, green: 0.40, blue: 0.40)
        case .blunder:    return Color(red: 0.80, green: 0.25, blue: 0.22)
        case .book:       return Color(red: 0.63, green: 0.45, blue: 0.30)
        case .forced:     return Color(red: 0.55, green: 0.55, blue: 0.57)
        }
    }
}

/// В каком углу клетки рисуется значок
public enum BoardBadgeCorner: Hashable, Sendable {
    /// Справа сверху — обычное место оценки хода
    case topTrailing
    /// Слева сверху — второй значок у того же хода (например, «книжный»)
    case topLeading
}

/// Значок, привязанный к клетке.
public struct BoardBadge: Hashable, Sendable {
    public let square: Square
    public let kind: BoardBadgeKind
    public let corner: BoardBadgeCorner

    public init(square: Square, kind: BoardBadgeKind, corner: BoardBadgeCorner = .topTrailing) {
        self.square = square
        self.kind = kind
        self.corner = corner
    }
}
