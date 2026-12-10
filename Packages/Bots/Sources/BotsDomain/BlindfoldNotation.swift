//
//  BlindfoldNotation.swift
//  BotsDomain
//
//  Разбор хода, набранного вручную в партии вслепую.
//

import Foundation
import ChessCore

/// Почему набранный ход не принят. Текст для экрана — в Presentation.
public enum BlindfoldMoveError: Error, Equatable, Sendable {
    /// Ничего не набрано
    case empty
    /// Набранное — не запись хода
    case unrecognized
    /// Запись понятна, но такого хода в позиции нет
    case illegal
    /// Ход могут сделать несколько фигур — нужна вертикаль или горизонталь
    case ambiguous
    /// Пешка доходит до последней горизонтали, а фигура превращения не указана
    case promotionPieceRequired
}

/// Ход из записи SAN, набранной человеком.
///
/// Разбор нестрогий: значки взятия, шаха, мата и оценки (`x + # ! ?`), знак
/// превращения `=`, дефис и пробелы можно ставить или не ставить — ход
/// определяют фигура, клетка и уточнение. Принимается и длинная запись
/// (`e2e4`, `Ng1-f3`). Рокировка — буквой O или нулём.
///
/// Регистр значим для первой буквы `b`: строчная — вертикаль пешки (`bxc3`),
/// прописная — слон. Прочие буквы фигур (`k q r n`) с вертикалями не
/// совпадают, поэтому принимаются в любом регистре.
public enum BlindfoldNotation {

    public static func move(from text: String, in game: ChessGame) -> Result<UCIMove, BlindfoldMoveError> {
        let compact = text.filter { !$0.isWhitespace }
        guard !compact.isEmpty else { return .failure(.empty) }

        if let side = castlingSide(compact) {
            return castle(side, in: game)
        }
        guard let pattern = Pattern(compact) else { return .failure(.unrecognized) }
        return resolve(pattern, in: game)
    }

    // MARK: - Возможное начало хода

    /// Может ли набранное стать записью хода хоть в какой-то позиции.
    ///
    /// Позиция не учитывается — только устройство записи: что за чем может
    /// идти, превращение только на первой или последней горизонтали, пешка
    /// бьёт только на соседнюю вертикаль. Панель кнопок не даёт набрать то,
    /// что ходом не станет никогда.
    public static func isPossiblePrefix(_ text: String) -> Bool {
        let chars = Array(text.filter { !$0.isWhitespace })
        guard Prefix.patterns.contains(where: { $0.accepts(prefix: chars) }) else { return false }
        return pawnCaptureIsAdjacent(chars)
    }

    /// Взятие пешкой (`exd`, `ed`) — только на соседнюю вертикаль
    private static func pawnCaptureIsAdjacent(_ chars: [Character]) -> Bool {
        let letters = chars.filter { !"x×:-".contains($0) }
        guard letters.count >= 2,
              let from = Prefix.fileIndex(letters[0]),
              let to = Prefix.fileIndex(letters[1]) else { return true }
        return abs(from - to) == 1
    }

    /// Шаблоны записи: последовательность классов символов, часть необязательна.
    private enum Prefix {
        struct Step {
            let allowed: String
            let isOptional: Bool
        }

        struct Pattern {
            let steps: [Step]

            /// Можно ли пройти шаблон по этим символам, не обязательно до конца
            func accepts(prefix chars: [Character]) -> Bool {
                var states = closure([0])
                for char in chars {
                    var next: Set<Int> = []
                    for index in states where index < steps.count && steps[index].allowed.contains(char) {
                        next.insert(index + 1)
                    }
                    states = closure(next)
                    if states.isEmpty { return false }
                }
                return true
            }

            /// Необязательный шаг можно пропустить
            private func closure(_ states: Set<Int>) -> Set<Int> {
                var result = states
                var queue = Array(states)
                while let index = queue.popLast() {
                    if index < steps.count, steps[index].isOptional, !result.contains(index + 1) {
                        result.insert(index + 1)
                        queue.append(index + 1)
                    }
                }
                return result
            }
        }

        static func fileIndex(_ char: Character) -> Int? {
            guard let ascii = char.asciiValue, (97...104).contains(ascii) else { return nil }
            return Int(ascii) - 97
        }

        private static func step(_ allowed: String, optional: Bool = false) -> Step {
            Step(allowed: allowed, isOptional: optional)
        }

        private static let piece = step("KQRBNkqrn")
        private static let file = step("abcdefgh")
        private static let rank = step("12345678")
        private static let middleRank = step("234567")
        private static let lastRank = step("18")
        private static let promotion = step("QRBNqrbn")
        private static let castle = step("Oo0")
        private static let tail = [step("+#", optional: true), step("!?", optional: true), step("!?", optional: true)]
        private static let dash = step("-", optional: true)
        private static let capture = step("x×:", optional: true)
        private static let equals = step("=", optional: true)

        static let patterns: [Pattern] = [
            // Nf3, Nbd2, R1a2, Qh4xe1, Ng1-f3
            [piece, step("abcdefgh", optional: true), step("12345678", optional: true), dash, capture, file, rank],
            // e4
            [file, middleRank],
            // e8=Q
            [file, lastRank, equals, promotion],
            // exd5
            [file, capture, file, middleRank],
            // exd8=Q
            [file, capture, file, lastRank, equals, promotion],
            // e2e4, e2-e4
            [file, rank, dash, capture, file, middleRank],
            // e7e8=Q
            [file, rank, dash, capture, file, lastRank, equals, promotion],
            // O-O
            [castle, dash, castle],
            // O-O-O
            [castle, dash, castle, dash, castle],
        ].map { Pattern(steps: $0 + tail) }
    }

    // MARK: - Рокировка

    private enum CastlingSide { case kingside, queenside }

    private static func castlingSide(_ text: String) -> CastlingSide? {
        let letters = text
            .uppercased()
            .replacingOccurrences(of: "0", with: "O")
            .filter { !"-+#!?".contains($0) }
        switch letters {
        case "OO": return .kingside
        case "OOO": return .queenside
        default: return nil
        }
    }

    /// Рокировка — ход короля на две клетки по горизонтали
    private static func castle(_ side: CastlingSide, in game: ChessGame) -> Result<UCIMove, BlindfoldMoveError> {
        let color = game.position.sideToMove
        for (from, targets) in game.allLegalMoves {
            guard let piece = game.position.board[from], piece.type == .king, piece.color == color else { continue }
            for to in targets where to.row == from.row {
                let shift = to.col - from.col
                if (side == .kingside && shift == 2) || (side == .queenside && shift == -2) {
                    return .success(UCIMove(from: from, to: to))
                }
            }
        }
        return .failure(.illegal)
    }

    // MARK: - Обычный ход

    /// Разобранная запись: фигура, необязательная клетка откуда (целиком
    /// или частью), клетка куда и фигура превращения.
    private struct Pattern {
        var piece: PieceType = .pawn
        var fromFile: Int?
        var fromRank: Int?
        var to: Square
        var promotion: PieceType?

        init?(_ text: String) {
            var chars = Array(text.filter { !"x×:-=+#!?".contains($0) })
            guard !chars.isEmpty else { return nil }

            // буква фигуры в начале; строчная b — вертикаль, не слон
            if let type = Self.pieceType(chars[0], allowLowercase: chars[0] != "b") {
                piece = type
                chars.removeFirst()
            }

            // буква фигуры после клетки — превращение
            if let last = chars.last, last.isLetter, let type = Self.pieceType(last, allowLowercase: true) {
                promotion = type
                chars.removeLast()
            }
            if promotion != nil && piece != .pawn { return nil }

            guard chars.count >= 2,
                  let target = Square.from(algebraic: String(chars.suffix(2))) else { return nil }
            to = target

            for char in chars.dropLast(2) {
                if let file = Self.file(char), fromFile == nil, fromRank == nil {
                    fromFile = file
                } else if let rank = Self.rank(char), fromRank == nil {
                    fromRank = rank
                } else {
                    return nil
                }
            }
        }

        private static func pieceType(_ char: Character, allowLowercase: Bool) -> PieceType? {
            let letter = allowLowercase ? Character(char.uppercased()) : char
            switch letter {
            case "K": return .king
            case "Q": return .queen
            case "R": return .rook
            case "B": return .bishop
            case "N": return .knight
            default: return nil
            }
        }

        private static func file(_ char: Character) -> Int? {
            guard let ascii = char.asciiValue, (97...104).contains(ascii) else { return nil }
            return Int(ascii) - 97
        }

        private static func rank(_ char: Character) -> Int? {
            guard let digit = char.wholeNumberValue, (1...8).contains(digit) else { return nil }
            return digit - 1
        }
    }

    private static func resolve(_ pattern: Pattern, in game: ChessGame) -> Result<UCIMove, BlindfoldMoveError> {
        let color = game.position.sideToMove
        var candidates: [Square] = []

        for (from, targets) in game.allLegalMoves where targets.contains(pattern.to) {
            guard let piece = game.position.board[from],
                  piece.color == color,
                  piece.type == pattern.piece else { continue }
            if let file = pattern.fromFile, from.col != file { continue }
            if let rank = pattern.fromRank, from.row != rank { continue }
            // пешка без вертикали только идёт вперёд: «d5» — не взятие с e4
            if piece.type == .pawn, pattern.fromFile == nil, from.col != pattern.to.col { continue }
            // рокировка записывается O-O, а не ходом короля
            if piece.type == .king, abs(pattern.to.col - from.col) == 2 { continue }
            candidates.append(from)
        }

        guard let from = candidates.first else { return .failure(.illegal) }
        guard candidates.count == 1 else { return .failure(.ambiguous) }

        let reachesLastRank = pattern.to.row == (color == .white ? 7 : 0)
        let isPromotion = pattern.piece == .pawn && reachesLastRank
        if isPromotion && pattern.promotion == nil { return .failure(.promotionPieceRequired) }
        if !isPromotion && pattern.promotion != nil { return .failure(.illegal) }
        if pattern.promotion == .king { return .failure(.illegal) }

        return .success(UCIMove(from: from, to: pattern.to, promotion: pattern.promotion))
    }
}
