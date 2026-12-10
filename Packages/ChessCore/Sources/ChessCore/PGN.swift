//
//  PGN.swift
//  ChessCore
//
//  Created by Anton Angel on 28/08/2026.
//

import Foundation

public struct PGNTags {
    public var event: String = "Casual Game"
    public var site: String = "ChessApp"
    public var date: String = "????.??.??"
    public var round: String = "-"
    public var white: String = "White"
    public var black: String = "Black"
    public var result: String = "*"
    public var startFEN: String?

    public init() {}
}

public enum PGN {

    // MARK: - Export

    public static func export(game: ChessGame, tags: PGNTags = PGNTags()) -> String {
        var lines: [String] = []

        lines.append("[Event \"\(tags.event)\"]")
        lines.append("[Site \"\(tags.site)\"]")
        lines.append("[Date \"\(tags.date)\"]")
        lines.append("[Round \"\(tags.round)\"]")
        lines.append("[White \"\(tags.white)\"]")
        lines.append("[Black \"\(tags.black)\"]")
        lines.append("[Result \"\(tags.result)\"]")

        if let startFEN = tags.startFEN {
            lines.append("[SetUp \"1\"]")
            lines.append("[FEN \"\(startFEN)\"]")
        }

        lines.append("")
        lines.append(movesText(game.sanHistory) + " " + tags.result)

        return lines.joined(separator: "\n")
    }

    private static func movesText(_ sanMoves: [String]) -> String {
        var parts: [String] = []
        for (index, san) in sanMoves.enumerated() {
            if index % 2 == 0 {
                parts.append("\(index / 2 + 1). \(san)")
            } else {
                parts.append(san)
            }
        }
        return parts.joined(separator: " ")
    }

    // MARK: - Import

    public struct ParsedGame {
        public let tags: [String: String]
        public let sanMoves: [String]
    }

    public static func parse(_ pgn: String) -> ParsedGame {
        var tags: [String: String] = [:]
        var moveLines: [String] = []

        for rawLine in pgn.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("[") && line.hasSuffix("]") {
                let content = line.dropFirst().dropLast()
                guard let spaceIndex = content.firstIndex(of: " ") else { continue }
                let key = String(content[content.startIndex..<spaceIndex])
                let value = String(content[content.index(after: spaceIndex)...])
                    .trimmingCharacters(in: CharacterSet(charactersIn: "\""))
                tags[key] = value
            } else if !line.isEmpty {
                moveLines.append(line)
            }
        }

        return ParsedGame(tags: tags, sanMoves: tokenize(moveLines.joined(separator: " ")))
    }

    private static func tokenize(_ text: String) -> [String] {
        var cleaned = text

        // убрать комментарии в фигурных скобках
        while let open = cleaned.firstIndex(of: "{"), let close = cleaned.firstIndex(of: "}"), open < close {
            cleaned.removeSubrange(open...close)
        }

        let results = ["1-0", "0-1", "1/2-1/2", "*"]

        return cleaned
            .split(separator: " ")
            .map(String.init)
            .filter { token in
                !token.isEmpty
                && !results.contains(token)
                && !token.hasSuffix(".")           // "1." "2."
                && Int(token) == nil               // голые номера
                && !token.hasPrefix("$")           // NAG-аннотации
            }
    }
}
