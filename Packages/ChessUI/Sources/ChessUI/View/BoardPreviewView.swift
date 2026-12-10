//
//  BoardPreviewView.swift
//  ChessUI
//

import SwiftUI

/// Вырезка из левого нижнего угла доски в заданной теме — для экрана «Темы».
/// Неподвижная, без жестов; размер задаётся размером клетки.
public struct BoardPreviewView: View {
    private let theme: BoardTheme
    private let columns: Int
    private let rows: Int
    private let cellSize: CGFloat
    private let showsPieces: Bool
    private let showsCoordinates: Bool
    private let showsArrow: Bool

    public init(
        theme: BoardTheme,
        columns: Int = 4,
        rows: Int = 3,
        cellSize: CGFloat = 56,
        showsPieces: Bool = true,
        showsCoordinates: Bool = true,
        showsArrow: Bool = false
    ) {
        self.theme = theme
        self.columns = columns
        self.rows = rows
        self.cellSize = cellSize
        self.showsPieces = showsPieces
        self.showsCoordinates = showsCoordinates
        self.showsArrow = showsArrow
    }

    /// Фигуры вырезки: ряд сверху, колонка слева. Что не влезло — пропускается.
    private struct Placement {
        let row: Int
        let col: Int
        let color: String
        let type: String
    }

    private static let placements: [Placement] = [
        Placement(row: 0, col: 0, color: "black", type: "knight"),
        Placement(row: 0, col: 1, color: "white", type: "knight"),
        Placement(row: 1, col: 0, color: "black", type: "pawn"),
        Placement(row: 1, col: 1, color: "white", type: "pawn"),
        Placement(row: 0, col: 2, color: "black", type: "bishop"),
        Placement(row: 0, col: 3, color: "white", type: "rook"),
        Placement(row: 1, col: 2, color: "black", type: "pawn"),
        Placement(row: 1, col: 3, color: "white", type: "pawn")
    ]

    private var isInside: Bool { showsCoordinates && theme.coordinates == .inside }
    private var isOutside: Bool { showsCoordinates && theme.coordinates == .outside }
    private var margin: CGFloat { isOutside ? cellSize * 0.42 : 0 }
    private var labelFont: Font { .system(size: cellSize * 0.24, weight: .semibold) }

    public var body: some View {
        VStack(spacing: 0) {
            if isOutside { fileLabels }

            HStack(alignment: .top, spacing: 0) {
                if isOutside { rankLabels }

                VStack(spacing: 0) {
                    ForEach(0..<rows, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<columns, id: \.self) { col in
                                cell(row: row, col: col)
                            }
                        }
                    }
                }
                .overlay { if showsArrow { arrow } }
                .clipShape(RoundedRectangle(cornerRadius: 6))

                if isOutside { rankLabels }
            }

            if isOutside { fileLabels }
        }
        .accessibilityHidden(true)
    }

    /// Стрелка по диагонали из левой нижней клетки в правую верхнюю
    private var arrow: some View {
        ArrowShape(
            start: CGPoint(x: cellSize * 0.5, y: cellSize * (CGFloat(rows) - 0.5)),
            end: CGPoint(x: cellSize * (CGFloat(columns) - 0.5), y: cellSize * 0.5),
            thickness: cellSize * 0.22,
            headLength: cellSize * 0.42,
            headWidth: cellSize * 0.55
        )
        .arrowFill(theme.arrowColor.opacity(0.85), outline: theme.arrowOutline, squareSize: cellSize)
        .allowsHitTesting(false)
    }

    private var rankLabels: some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { row in
                Text("\(rows - row)")
                    .frame(width: margin, height: cellSize)
            }
        }
        .font(labelFont)
        .foregroundStyle(.secondary)
    }

    private var fileLabels: some View {
        HStack(spacing: 0) {
            ForEach(0..<columns, id: \.self) { col in
                Text(letter(col))
                    .frame(width: cellSize, height: margin)
            }
        }
        .padding(.horizontal, margin)
        .font(labelFont)
        .foregroundStyle(.secondary)
    }

    private func cell(row: Int, col: Int) -> some View {
        // левый нижний угол — тёмная клетка, как a1
        let isLight = ((rows - 1 - row) + col) % 2 == 1
        let labelColor = isLight ? theme.darkSquare : theme.lightSquare

        return ZStack {
            Rectangle().fill(isLight ? theme.lightSquare : theme.darkSquare)

            if showsPieces, let piece = Self.placements.first(where: { $0.row == row && $0.col == col }) {
                Image("\(theme.pieceSet)-\(piece.color)-\(piece.type)", bundle: .module)
                    .resizable()
                    .scaledToFit()
                    .padding(cellSize * 0.04)
            }
        }
        .overlay(alignment: .topLeading) {
            if isInside && col == 0 {
                Text("\(rows - row)")
                    .font(labelFont)
                    .foregroundStyle(labelColor)
                    .padding(.leading, cellSize * 0.05)
                    .padding(.top, cellSize * 0.02)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if isInside && row == rows - 1 {
                Text(letter(col))
                    .font(labelFont)
                    .foregroundStyle(labelColor)
                    .padding(.trailing, cellSize * 0.05)
                    .padding(.bottom, cellSize * 0.02)
            }
        }
        .frame(width: cellSize, height: cellSize)
    }

    private func letter(_ col: Int) -> String {
        String(Character(UnicodeScalar(UInt8(97 + col))))
    }
}

#Preview {
    VStack(spacing: 20) {
        BoardPreviewView(theme: .green)
        BoardPreviewView(theme: BoardTheme(colors: .wood, pieces: .classic, coordinates: .outside))
    }
    .padding()
}
