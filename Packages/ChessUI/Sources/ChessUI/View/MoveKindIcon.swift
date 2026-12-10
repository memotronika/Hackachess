//
//  MoveKindIcon.swift
//  ChessUI
//

import SwiftUI

/// Кружок категории хода: цвет категории, знак или иконка внутри.
/// Для VoiceOver — название категории.
public struct MoveKindIcon: View {
    let kind: BoardBadgeKind
    var size: CGFloat

    public init(kind: BoardBadgeKind, size: CGFloat = 24) {
        self.kind = kind
        self.size = size
    }

    public var body: some View {
        ZStack {
            Circle().fill(kind.color)
            if let image = kind.systemImage {
                Image(systemName: image)
                    .font(.system(size: size * 0.5, weight: .bold))
            } else {
                Text(verbatim: kind.symbol)
                    .font(.system(size: size * 0.55, weight: .heavy, design: .rounded))
            }
        }
        .foregroundStyle(.white)
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.title)
    }
}
