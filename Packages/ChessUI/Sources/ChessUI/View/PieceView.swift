//
//  PieceView.swift
//  ChessUI
//

import SwiftUI
import ChessCore

/// Фигура в оформлении текущей темы. Нужна экранам, которые рисуют
/// фигуры вне доски, — например, палитре редактора позиции.
public struct PieceView: View {
    @Environment(\.boardTheme) private var theme

    private let piece: Piece
    private let size: CGFloat

    public init(piece: Piece, size: CGFloat) {
        self.piece = piece
        self.size = size
    }

    public var body: some View {
        Image("\(theme.pieceSet)-\(piece.color.rawValue)-\(piece.type.rawValue)", bundle: .module)
            .resizable()
            .scaledToFit()
            .frame(width: size * 0.95, height: size)
    }
}
