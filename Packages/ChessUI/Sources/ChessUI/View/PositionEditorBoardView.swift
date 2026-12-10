//
//  PositionEditorBoardView.swift
//  ChessUI
//

import SwiftUI
import ChessCore

/// Доска для расстановки позиции. Нажатие на клетку и перенос фигуры
/// пальцем — как в игре: фигура увеличивается, следует за пальцем,
/// а под клеткой приземления рисуется тёмный круг. Что значит каждое
/// действие, решает редактор.
public struct PositionEditorBoardView: View {
    @Environment(\.boardTheme) private var theme

    private let board: Board
    private let isFlipped: Bool
    private let onTap: (Square) -> Void
    private let onMove: (Square, Square) -> Void
    private let onRemove: (Square) -> Void

    /// Клетка, с которой унесена фигура, пока палец не отпущен
    @State private var dragFrom: Square?
    @State private var dragOffset: CGSize = .zero
    @State private var hovered: Square?

    private let dragThreshold: CGFloat = 5

    public init(
        board: Board,
        isFlipped: Bool = false,
        onTap: @escaping (Square) -> Void,
        onMove: @escaping (Square, Square) -> Void = { _, _ in },
        onRemove: @escaping (Square) -> Void = { _ in }
    ) {
        self.board = board
        self.isFlipped = isFlipped
        self.onTap = onTap
        self.onMove = onMove
        self.onRemove = onRemove
    }

    private var displayRows: [Int] {
        isFlipped ? Array(0..<8) : Array((0..<8).reversed())
    }

    private var displayCols: [Int] {
        isFlipped ? Array((0..<8).reversed()) : Array(0..<8)
    }

    public var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            // Координаты снаружи — полоса со всех четырёх сторон, как на игровой доске
            let isOutside = theme.coordinates == .outside
            let margin = isOutside ? side * 0.045 : 0
            let boardSide = side - 2 * margin
            let squareSize = boardSide / 8

            VStack(spacing: 0) {
                ForEach(displayRows, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(displayCols, id: \.self) { col in
                            cell(row: row, col: col, squareSize: squareSize)
                        }
                    }
                }
            }
            .frame(width: boardSide, height: boardSide)
            .overlay { dragOverlay(squareSize: squareSize) }
            .contentShape(Rectangle())
            .gesture(boardGesture(squareSize: squareSize))
            .overlay(alignment: .topLeading) {
                if isOutside { rankLabels(squareSize: squareSize, margin: margin).offset(x: -margin) }
            }
            .overlay(alignment: .topTrailing) {
                if isOutside { rankLabels(squareSize: squareSize, margin: margin).offset(x: margin) }
            }
            .overlay(alignment: .topLeading) {
                if isOutside { fileLabels(squareSize: squareSize, margin: margin).offset(y: -margin) }
            }
            .overlay(alignment: .bottomLeading) {
                if isOutside { fileLabels(squareSize: squareSize, margin: margin).offset(y: margin) }
            }
            .padding(margin)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func rankLabels(squareSize: CGFloat, margin: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(displayRows, id: \.self) { row in
                Text("\(row + 1)")
                    .frame(width: margin, height: squareSize)
            }
        }
        .font(.system(size: squareSize * 0.26, weight: .semibold))
        .foregroundStyle(.secondary)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func fileLabels(squareSize: CGFloat, margin: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(displayCols, id: \.self) { col in
                Text(String(Character(UnicodeScalar(UInt8(97 + col)))))
                    .frame(width: squareSize, height: margin)
            }
        }
        .font(.system(size: squareSize * 0.26, weight: .semibold))
        .foregroundStyle(.secondary)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func cell(row: Int, col: Int, squareSize: CGFloat) -> some View {
        if let square = Square(row: row, col: col) {
            ZStack {
                SquareView(
                    square: square,
                    hasPiece: board[square] != nil,
                    isFlipped: isFlipped
                )

                if let piece = board[square], dragFrom != square {
                    PieceView(piece: piece, size: squareSize)
                }
            }
            .frame(width: squareSize, height: squareSize)
        }
    }

    // MARK: - Перенос

    /// Тёмный круг под клеткой приземления и фигура под пальцем
    private func dragOverlay(squareSize: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            if let hovered {
                Circle()
                    .fill(Color.black.opacity(0.25))
                    .frame(width: squareSize * 2, height: squareSize * 2)
                    .position(center(of: hovered, squareSize: squareSize))
            }

            if let from = dragFrom, let piece = board[from] {
                PieceView(piece: piece, size: squareSize)
                    .scaleEffect(1.9)
                    .offset(y: -squareSize * 0.55)
                    .position(center(of: from, squareSize: squareSize))
                    .offset(dragOffset)
            }
        }
        .frame(width: squareSize * 8, height: squareSize * 8, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    private func boardGesture(squareSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if dragFrom == nil {
                    let distance = max(abs(value.translation.width), abs(value.translation.height))
                    guard distance > dragThreshold,
                          let start = square(at: value.startLocation, squareSize: squareSize),
                          board[start] != nil else { return }
                    dragFrom = start
                }

                dragOffset = value.translation
                hovered = square(at: value.location, squareSize: squareSize)
            }
            .onEnded { value in
                let target = square(at: value.location, squareSize: squareSize)

                if let from = dragFrom {
                    // за пределами доски фигура убирается
                    if let target {
                        if target != from { onMove(from, target) }
                    } else {
                        onRemove(from)
                    }
                } else if let target {
                    onTap(target)
                }

                dragFrom = nil
                dragOffset = .zero
                hovered = nil
            }
    }

    private func square(at point: CGPoint, squareSize: CGFloat) -> Square? {
        guard point.x >= 0, point.y >= 0 else { return nil }
        let column = Int(point.x / squareSize)
        let rowIndex = Int(point.y / squareSize)
        guard (0..<8).contains(column), (0..<8).contains(rowIndex) else { return nil }

        return Square(
            row: isFlipped ? rowIndex : 7 - rowIndex,
            col: isFlipped ? 7 - column : column
        )
    }

    private func center(of square: Square, squareSize: CGFloat) -> CGPoint {
        let column = isFlipped ? 7 - square.col : square.col
        let rowIndex = isFlipped ? square.row : 7 - square.row
        return CGPoint(
            x: (CGFloat(column) + 0.5) * squareSize,
            y: (CGFloat(rowIndex) + 0.5) * squareSize
        )
    }
}
