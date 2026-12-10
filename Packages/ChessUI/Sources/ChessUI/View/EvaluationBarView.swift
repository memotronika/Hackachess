//
//  EvaluationBarView.swift
//  ChessUI
//

import SwiftUI

/// Горизонтальная шкала оценки: белая часть растёт, когда лучше белые,
/// чёрная — когда чёрные. Число стоит в половине того, кто лучше;
/// при равенстве — в обеих.
///
/// Шкала ничего не считает: ей отдают готовую долю и подписи.
public struct EvaluationBarView: View {

    /// Доля белых, 0...1
    public let whiteFraction: Double
    public let whiteLabel: String?
    public let blackLabel: String?

    /// Белая часть слева. Для доски, повёрнутой к чёрным, удобно
    /// поменять стороны местами.
    public let whiteOnLeft: Bool

    public init(
        whiteFraction: Double,
        whiteLabel: String?,
        blackLabel: String?,
        whiteOnLeft: Bool = true
    ) {
        self.whiteFraction = whiteFraction
        self.whiteLabel = whiteLabel
        self.blackLabel = blackLabel
        self.whiteOnLeft = whiteOnLeft
    }

    private var clampedFraction: Double {
        min(max(whiteFraction, 0), 1)
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack(alignment: whiteOnLeft ? .leading : .trailing) {
                Rectangle()
                    .fill(Color(white: 0.17))

                Rectangle()
                    .fill(Color.white)
                    .frame(width: geo.size.width * clampedFraction)

                HStack {
                    label(whiteOnLeft ? whiteLabel : blackLabel,
                          onWhite: whiteOnLeft)
                    Spacer(minLength: 0)
                    label(whiteOnLeft ? blackLabel : whiteLabel,
                          onWhite: !whiteOnLeft)
                }
                .padding(.horizontal, 8)
            }
            .animation(BoardMotion.moveAnimation, value: whiteFraction)
        }
        .frame(height: 22)
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .overlay(
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(Color.black.opacity(0.25), lineWidth: 0.5)
        )
    }

    @ViewBuilder
    private func label(_ text: String?, onWhite: Bool) -> some View {
        if let text {
            Text(text)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(onWhite ? Color.black : Color.white)
        }
    }
}

#Preview {
    EvaluationBarView(whiteFraction: 0.8, whiteLabel: "0.5384", blackLabel: "0.2", whiteOnLeft: true)
}
