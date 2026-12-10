//
//  MiniBoardView.swift
//  ChessUI
//

import SwiftUI
import ChessCore

/// Неподвижная доска для карточек: позиция и подсветка последнего хода.
/// Без жестов, стрелок и анимаций — дешёвая для списков и лент.
public struct MiniBoardView: View {
    @Environment(\.boardTheme) private var theme

    private let position: Position
    private let lastMove: (from: Square, to: Square)?
    private let isFlipped: Bool

    public init(position: Position, lastMove: (from: Square, to: Square)? = nil, isFlipped: Bool = false) {
        self.position = position
        self.lastMove = lastMove
        self.isFlipped = isFlipped
    }

    /// Позиция строкой FEN; нечитаемая — начальная расстановка
    public init(fen: String, lastMove: (from: Square, to: Square)? = nil, isFlipped: Bool = false) {
        let parsed = (try? FEN.parse(fen)) ?? Position(board: .classicStart(), sideToMove: .white)
        self.init(position: parsed, lastMove: lastMove, isFlipped: isFlipped)
    }

    public var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height) / 8
            VStack(spacing: 0) {
                ForEach(0..<8, id: \.self) { line in
                    HStack(spacing: 0) {
                        ForEach(0..<8, id: \.self) { column in
                            cell(row: isFlipped ? line : 7 - line, col: isFlipped ? 7 - column : column, size: size)
                        }
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func cell(row: Int, col: Int, size: CGFloat) -> some View {
        let square = Square(row: row, col: col)
        let isLight = (row + col) % 2 == 1
        ZStack {
            Rectangle().fill(isLight ? theme.lightSquare : theme.darkSquare)
            if let square, let lastMove, square == lastMove.from || square == lastMove.to {
                Rectangle().fill(theme.lastMoveColor)
            }
            if let square, let piece = position.board[square] {
                Image("\(theme.pieceSet)-\(piece.color.rawValue)-\(piece.type.rawValue)", bundle: .module)
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.04)
            }
        }
        .frame(width: size, height: size)
    }
}
