//
//  BoardArrows.swift
//  ChessUI
//
//  Created by Anton Angel on 04/09/2026.
//



import SwiftUI
import ChessCore

/// Стрелка между двумя клетками
public struct BoardArrow: Hashable, Identifiable {
    public let from: Square
    public let to: Square

    public var id: String { "\(from.row)-\(from.col)-\(to.row)-\(to.col)" }

    public init(from: Square, to: Square) {
        self.from = from
        self.to = to
    }
}

/// Форма стрелки с наконечником
struct ArrowShape: Shape {
    var start: CGPoint
    var end: CGPoint
    let thickness: CGFloat
    let headLength: CGFloat
    let headWidth: CGFloat

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get {
            AnimatablePair(
                AnimatablePair(start.x, start.y),
                AnimatablePair(end.x, end.y)
            )
        }
        set {
            start = CGPoint(x: newValue.first.first, y: newValue.first.second)
            end = CGPoint(x: newValue.second.first, y: newValue.second.second)
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()

        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = sqrt(dx * dx + dy * dy)
        guard length > 1 else { return path }

        // единичный вектор направления и перпендикуляр к нему
        let ux = dx / length
        let uy = dy / length
        let px = -uy
        let py = ux

        // наконечник не должен быть длиннее самой стрелки
        let head = min(headLength, length * 0.6)
        let shaftLength = length - head
        let shaftEnd = CGPoint(x: start.x + ux * shaftLength, y: start.y + uy * shaftLength)

        let halfShaft = thickness / 2
        let halfHead = headWidth / 2

        path.move(to: CGPoint(x: start.x + px * halfShaft, y: start.y + py * halfShaft))
        path.addLine(to: CGPoint(x: shaftEnd.x + px * halfShaft, y: shaftEnd.y + py * halfShaft))
        path.addLine(to: CGPoint(x: shaftEnd.x + px * halfHead, y: shaftEnd.y + py * halfHead))
        path.addLine(to: end)
        path.addLine(to: CGPoint(x: shaftEnd.x - px * halfHead, y: shaftEnd.y - py * halfHead))
        path.addLine(to: CGPoint(x: shaftEnd.x - px * halfShaft, y: shaftEnd.y - py * halfShaft))
        path.addLine(to: CGPoint(x: start.x - px * halfShaft, y: start.y - py * halfShaft))

        // закругляем хвост стрелки полукругом вокруг start
        let p1Angle = atan2(py, px)
        let p2Angle = atan2(-py, -px)
        path.addArc(
            center: start,
            radius: halfShaft,
            startAngle: Angle(radians: Double(p2Angle)),
            endAngle: Angle(radians: Double(p1Angle)),
            clockwise: true
        )

        path.closeSubpath()
        return path
    }
}

enum AnnotationStyle {
    static let opacity: Double = 0.75
}

/// Обводка стрелки (настройка темы). Рисуется поверх заливки по контуру.
enum ArrowOutlineStyle {
    static let color = Color.black.opacity(0.65)
    static func width(squareSize: CGFloat) -> CGFloat { max(1, squareSize * 0.035) }
}

extension Shape {
    /// Заливка стрелки и, если включено в теме, обводка по контуру
    func arrowFill(_ color: Color, outline: Bool, squareSize: CGFloat) -> some View {
        self.fill(color)
            .overlay {
                if outline {
                    self.stroke(ArrowOutlineStyle.color,
                                style: StrokeStyle(lineWidth: ArrowOutlineStyle.width(squareSize: squareSize),
                                                   lineJoin: .round))
                }
            }
    }
}
