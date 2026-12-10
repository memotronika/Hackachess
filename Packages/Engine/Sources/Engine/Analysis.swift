//
//  Analysis.swift
//  Engine
//
//  Типы потокового анализа позиции и разбор строк `info` протокола UCI.
//

import Foundation

/// Оценка глазами движка — всегда с точки зрения стороны, чей ход.
/// Перевод к белым делает вызывающий: движок не знает, кто «наш».
public enum EngineScore: Sendable, Equatable {
    /// Сотые доли пешки
    case centipawns(Int)
    /// Мат через N ходов: положительное — ставит сторона, чей ход,
    /// отрицательное — ставят ей
    case mate(Int)

    public var negated: EngineScore {
        switch self {
        case .centipawns(let value): return .centipawns(-value)
        case .mate(let moves):       return .mate(-moves)
        }
    }
}

/// Одна линия анализа: лучший ход и продолжение за ним.
public struct AnalysisLine: Sendable, Equatable {
    /// Место линии среди найденных: 1 — лучшая
    public let rank: Int
    public let depth: Int
    public let score: EngineScore
    /// Ходы в нотации UCI ("e2e4", "e7e8q")
    public let pv: [String]

    public var move: String? { pv.first }

    public init(rank: Int, depth: Int, score: EngineScore, pv: [String]) {
        self.rank = rank
        self.depth = depth
        self.score = score
        self.pv = pv
    }
}

/// Снимок результатов поиска на очередной итерации.
///
/// Каждый снимок полный: в нём все линии, найденные на этой итерации,
/// поэтому промежуточные можно спокойно пропускать.
public struct AnalysisUpdate: Sendable, Equatable {
    public let depth: Int
    /// По возрастанию `rank`. Линий может быть меньше запрошенных —
    /// у позиции просто нет стольких ходов.
    public let lines: [AnalysisLine]

    public var best: AnalysisLine? { lines.first }
}

/// Когда поиск останавливается: по времени или по глубине,
/// смотря что наступит раньше.
public struct AnalysisLimits: Sendable, Equatable {
    public let movetime: Duration
    public let depth: Int

    public init(movetime: Duration, depth: Int) {
        self.movetime = movetime
        self.depth = depth
    }

    /// 4 секунды или глубина 30
    public static let standard = AnalysisLimits(movetime: .seconds(4), depth: 30)
}

// MARK: - Разбор строк info

/// Разбирает строки вида
/// `info multipv 1 depth 12 score cp 31 time 120 nodes 90000 pv e2e4 e7e5`.
///
/// Всё, что не несёт полной картины (нет оценки, глубины или хода),
/// и всё, где оценка ненадёжна (границы окна поиска), отбрасывается.
enum UCIInfoParser {

    static func parse(_ line: String) -> AnalysisLine? {
        guard !line.hasPrefix("info string") else { return nil }

        let tokens = line.split(separator: " ")
        var depth: Int?
        var rank = 1
        var score: EngineScore?
        var pv: [String] = []

        var index = 1 // tokens[0] == "info"
        while index < tokens.count {
            switch tokens[index] {
            case "depth":
                guard index + 1 < tokens.count else { return nil }
                depth = Int(tokens[index + 1])
                index += 2

            case "multipv":
                guard index + 1 < tokens.count, let value = Int(tokens[index + 1]) else { return nil }
                rank = value
                index += 2

            case "score":
                guard index + 2 < tokens.count, let value = Int(tokens[index + 2]) else { return nil }
                switch tokens[index + 1] {
                case "cp":   score = .centipawns(value)
                case "mate": score = .mate(value)
                default:     return nil
                }
                index += 3

            case "lowerbound", "upperbound":
                // окно поиска не сошлось — оценка приблизительная
                return nil

            case "pv":
                pv = tokens[(index + 1)...].map(String.init).filter(isUCIMove)
                index = tokens.count

            default:
                index += 1
            }
        }

        guard let depth, let score, !pv.isEmpty else { return nil }
        return AnalysisLine(rank: rank, depth: depth, score: score, pv: pv)
    }

    /// "e2e4" или "e7e8q"
    private static func isUCIMove(_ text: String) -> Bool {
        let characters = Array(text.utf8)
        guard characters.count == 4 || characters.count == 5 else { return false }

        func isFile(_ c: UInt8) -> Bool { c >= UInt8(ascii: "a") && c <= UInt8(ascii: "h") }
        func isRank(_ c: UInt8) -> Bool { c >= UInt8(ascii: "1") && c <= UInt8(ascii: "8") }

        guard isFile(characters[0]), isRank(characters[1]),
              isFile(characters[2]), isRank(characters[3]) else { return false }

        if characters.count == 5 {
            return "qrbn".utf8.contains(characters[4])
        }
        return true
    }
}
