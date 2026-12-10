//
//  PromotionPicker.swift
//  ChessUI
//
//  Created by Anton Angel on 04/09/2026.
//

import SwiftUI
import ChessCore

struct PromotionPickerView: View {
    @Environment(\.boardTheme) private var theme

    let color: PieceColor
    let squareSize: CGFloat
    let onSelect: (PieceType) -> Void
    let onCancel: () -> Void

    private let options: [PieceType] = [.queen, .rook, .bishop, .knight]

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .contentShape(Rectangle())
                .onTapGesture { onCancel() }

            HStack(spacing: 8) {
                ForEach(options, id: \.self) { type in
                    Button {
                        onSelect(type)
                    } label: {
                        Image("\(theme.pieceSet)-\(color.rawValue)-\(type.rawValue)", bundle: .module)
                            .resizable()
                            .scaledToFit()
                            .frame(width: squareSize * 0.85, height: squareSize * 0.85)
                            .padding(6)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(theme.lightSquare)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(.regularMaterial)
            )
        }
    }
}
