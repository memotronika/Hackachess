//
//  SquareView.swift
//  ChessUI
//

import SwiftUI
import ChessCore

public struct SquareView: View {
    @Environment(\.boardTheme) private var theme

    let square: Square
    let isSelected: Bool
    let isHighlighted: Bool
    let isLastMove: Bool
    let hasPiece: Bool
    let isFlipped : Bool
    var isLight: Bool {
        (square.col + square.row) % 2 == 1
    }
    

    public init(
        square: Square,
        isSelected: Bool = false,
        isHighlighted: Bool = false,
        isLastMove: Bool = false,
        hasPiece: Bool = false,
        isFlipped: Bool = false
    ) {
        self.square = square
        self.isSelected = isSelected
        self.isHighlighted = isHighlighted
        self.isLastMove = isLastMove
        self.hasPiece = hasPiece
        self.isFlipped = isFlipped
    }

    public var body: some View {
        ZStack {
            Rectangle()
                .fill(isLight ? theme.lightSquare : theme.darkSquare)

            // Подсветка последнего хода: проявляется к прибытию фигуры,
            // а гаснет быстро, чтобы не висеть на старых клетках.
            Rectangle()
                .fill(theme.lastMoveColor)
                .opacity(isLastMove ? 1 : 0)
                .animation(isLastMove ? BoardMotion.arrivalFade : BoardMotion.quickFade, value: isLastMove)

            Rectangle()
                .fill(theme.selectionColor)
                .opacity(isSelected ? 1 : 0)
                .animation(BoardMotion.quickFade, value: isSelected)

            if isHighlighted {
                GeometryReader { geo in
                    let size = min(geo.size.width, geo.size.height)
                    if hasPiece {
                        Circle()
                            .strokeBorder(theme.moveHintColor, lineWidth: size * 0.08)
                            .frame(width: size, height: size)
                    } else {
                        Circle()
                            .fill(theme.moveHintColor)
                            .frame(width: size * 0.3, height: size * 0.3)
                            .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    }
                }
                .transition(.opacity)
            }

            if theme.coordinates == .inside {
                coordinateLabels
            }
        }
        .animation(BoardMotion.quickFade, value: isHighlighted)
        .aspectRatio(1, contentMode: .fit)
    }

    @ViewBuilder
    private var coordinateLabels: some View {
        GeometryReader { geo in
            let fontSize = min(geo.size.width, geo.size.height) * 0.22
            let labelColor = isLight ? theme.darkSquare : theme.lightSquare
            if isFlipped {
                if square.row == 7 {
                    Text(fileLetter)
                        .font(.system(size: fontSize, weight: .semibold))
                        .foregroundStyle(labelColor)
                        .position(x: geo.size.width - fontSize * 0.4, y: geo.size.height - fontSize * 0.6)
                }
                if square.col == 7 {
                    Text("\(square.row + 1)")
                        .font(.system(size: fontSize, weight: .semibold))
                        .foregroundStyle(labelColor)
                        .position(x: fontSize * 0.4, y: fontSize * 0.6)
                }
            }
            else {
                if square.row == 0 {
                    Text(fileLetter)
                        .font(.system(size: fontSize, weight: .semibold))
                        .foregroundStyle(labelColor)
                        .position(x: geo.size.width - fontSize * 0.4, y: geo.size.height - fontSize * 0.6)
                }
                if square.col == 0 {
                    Text("\(square.row + 1)")
                        .font(.system(size: fontSize, weight: .semibold))
                        .foregroundStyle(labelColor)
                        .position(x: fontSize * 0.4, y: fontSize * 0.6)
                }
            }
        }
    }

    private var fileLetter: String {
        String(Character(UnicodeScalar(UInt8(97 + square.col))))
    }
}

#Preview {
    SquareView(square: Square(row: 0, col: 0)!, isSelected: false, isHighlighted: false, isLastMove: false, hasPiece: false, isFlipped: false)
}
