//
//  BoardView.swift
//  ChessUI
//

import ChessCore
import SwiftUI

public struct BoardView: View {
    @Environment(\.boardTheme) private var theme

    public let presenter: BoardPresenter

    public init(presenter: BoardPresenter) {
        self.presenter = presenter
    }

    /// Позиция берётся у фичи через dataSource. Пока источник не подключён —
    /// доска рисуется пустой, но не падает.
    private var board: Board {
        presenter.dataSource?.position.board ?? .empty()
    }

    public var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            // Координаты снаружи отнимают полосу со всех четырёх сторон
            let isOutside = theme.coordinates == .outside
            let margin = isOutside ? side * 0.045 : 0
            let boardSide = side - 2 * margin
            let squareSize = boardSide / 8

            ZStack(alignment: .topLeading) {
                squaresLayer(squareSize: squareSize)
                    .zIndex(0)

                hoverCircleLayer(squareSize: squareSize)
                    .zIndex(0.5)

                objectsLayer(squareSize: squareSize)
                    .zIndex(0.9)

                checkGlowLayer(squareSize: squareSize)
                    .zIndex(1.5)

                piecesLayer(squareSize: squareSize)
                    .zIndex(2)

                analysisArrowsLayer(squareSize: squareSize)
                    .zIndex(1.2)

                badgeLayer(squareSize: squareSize)
                    .zIndex(2.5)

                shieldLayer(squareSize: squareSize)
                    .zIndex(2.55)

                analysisPillsLayer(squareSize: squareSize)
                    .zIndex(2.6)

                annotationsLayer(squareSize: squareSize)
                    .zIndex(presenter.drawMode ? 3 : 1)

                draggedPieceLayer(squareSize: squareSize)
                    .zIndex(10)

                if presenter.isPromoting, let color = presenter.promotionColor {
                    PromotionPickerView(
                        color: color,
                        squareSize: squareSize,
                        onSelect: { presenter.completePromotion(with: $0) },
                        onCancel: { presenter.cancelPromotion() }
                    )
                    .rotationEffect(rotation(for: color))
                    .frame(width: boardSide, height: boardSide)
                    .zIndex(20)
                }
            }
            .frame(width: boardSide, height: boardSide)
            .contentShape(Rectangle())
            .gesture(boardGesture(squareSize: squareSize))
            .overlay(alignment: .topLeading) {
                if isOutside {
                    outsideRankLabels(squareSize: squareSize, margin: margin)
                        .offset(x: -margin)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isOutside {
                    outsideRankLabels(squareSize: squareSize, margin: margin)
                        .offset(x: margin)
                }
            }
            .overlay(alignment: .bottomLeading) {
                if isOutside {
                    outsideFileLabels(squareSize: squareSize, margin: margin)
                        .offset(y: margin)
                }
            }
            .overlay(alignment: .topLeading) {
                if isOutside {
                    outsideFileLabels(squareSize: squareSize, margin: margin)
                        .offset(y: -margin)
                }
            }
            .padding(margin)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Coordinates outside

    private func outsideRankLabels(squareSize: CGFloat, margin: CGFloat) -> some View {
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

    private func outsideFileLabels(squareSize: CGFloat, margin: CGFloat) -> some View {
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

    // MARK: - Layers

    private func squaresLayer(squareSize: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(displayRows, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(displayCols, id: \.self) { col in
                        let square = Square(row: row, col: col)!
                        SquareView(
                            square: square,
                            isSelected: presenter.selectedSquare == square,
                            isHighlighted: presenter.highlightedMoves.contains(square),
                            isLastMove: isLastMoveSquare(square),
                            hasPiece: board[square] != nil,
                            isFlipped: presenter.isFlipped
                        )
                        .frame(width: squareSize, height: squareSize)
                    }
                }
            }
        }
    }

    /// Звёзды и препятствия: над клетками, под стрелками и фигурами
    private func objectsLayer(squareSize: CGFloat) -> some View {
        ZStack {
            ForEach(presenter.objects.keys.sorted { ($0.row, $0.col) < ($1.row, $1.col) }, id: \.self) { square in
                if let object = presenter.objects[square] {
                    BoardObjectView(object: object, squareSize: squareSize)
                        .position(
                            x: centerX(for: square, squareSize: squareSize),
                            y: centerY(for: square, squareSize: squareSize)
                        )
                        .allowsHitTesting(false)
                        .transition(.scale(scale: 0, anchor: unitPoint(
                            x: centerX(for: square, squareSize: squareSize),
                            y: centerY(for: square, squareSize: squareSize), squareSize: squareSize))
                            .combined(with: .opacity))
                }
            }
        }
        .animation(.easeOut(duration: 0.2), value: presenter.objects)
    }

    @ViewBuilder
    private func hoverCircleLayer(squareSize: CGFloat) -> some View {
        if presenter.draggingFrom != nil, let hovered = presenter.hoveredSquare {
            Circle()
                .fill(Color.black.opacity(0.25))
                .frame(width: squareSize * 2, height: squareSize * 2)
                .position(
                    x: centerX(for: hovered, squareSize: squareSize),
                    y: centerY(for: hovered, squareSize: squareSize)
                )
                .allowsHitTesting(false)
                .animation(.easeOut(duration: 0.1), value: hovered)
        }
    }

    private func piecesLayer(squareSize: CGFloat) -> some View {
        // Анимация стоит на контейнере, а не на каждой фигуре: иначе
        // удаляемая (съеденная) фигура не получает анимацию и исчезает рывком.
        ZStack {
            ForEach(sortedPieces, id: \.id) { entry in
                if presenter.draggingFrom != entry.square,
                   let piece = board[entry.square] {
                    pieceImage(piece, squareSize: squareSize)
                        .position(
                            x: centerX(for: entry.square, squareSize: squareSize),
                            y: centerY(for: entry.square, squareSize: squareSize)
                        )
                        .allowsHitTesting(false)
                        // отпущенная пальцем фигура садится на клетку из поднятой
                        // (крупнее и выше), а не уменьшается рывком; съеденная
                        // фигура гаснет, пока ход доезжает
                        .transition(.asymmetric(
                            // масштаб — вокруг самой клетки: слой во всю доску, и
                            // от её центра фигуру отбрасывало далеко (видео 28.11)
                            insertion: presenter.droppedSquare == entry.square
                                ? .scale(scale: 1.6, anchor: unitPoint(
                                    x: centerX(for: entry.square, squareSize: squareSize),
                                    y: centerY(for: entry.square, squareSize: squareSize), squareSize: squareSize))
                                    .combined(with: .offset(y: -squareSize * 0.4))
                                : .identity,
                            removal: .opacity))
                }
            }
        }
        .animation(BoardMotion.moveAnimation, value: presenter.boardRevision)
    }

    @ViewBuilder
    private func draggedPieceLayer(squareSize: CGFloat) -> some View {
        if let from = presenter.draggingFrom, let piece = board[from] {
            pieceImage(piece, squareSize: squareSize)
                .scaleEffect(1 + 0.9 * presenter.dragLift)
                // поднятая фигура уходит от пальца — к дальнему для игрока краю
                .offset(y: (presenter.rotatesBlackPieces && piece.color == .black ? 1 : -1)
                    * squareSize * 0.55 * presenter.dragLift)
                .position(
                    x: centerX(for: from, squareSize: squareSize),
                    y: centerY(for: from, squareSize: squareSize)
                )
                .offset(presenter.dragOffset)
                .allowsHitTesting(false)
                .zIndex(10)
        }
    }

    /// Красное свечение под королём, которому объявлен шах.
    /// Радиальный градиент гаснет к краям, поэтому читается как подсветка,
    /// а не как закрашенная клетка.
    @ViewBuilder
    private func checkGlowLayer(squareSize: CGFloat) -> some View {
        if let square = presenter.checkedKingSquare {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.red.opacity(0.95),
                            Color.red.opacity(0.55),
                            Color.red.opacity(0.0)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: squareSize * 0.72
                    )
                )
                .frame(width: squareSize * 1.45, height: squareSize * 1.45)
                .position(
                    x: centerX(for: square, squareSize: squareSize),
                    y: centerY(for: square, squareSize: squareSize)
                )
                .allowsHitTesting(false)
                .transition(.opacity)
                .animation(.easeOut(duration: 0.18), value: square)
        }
    }

    private func badgeLayer(squareSize: CGFloat) -> some View {
        ZStack {
        ForEach([presenter.badge, presenter.secondaryBadge].compactMap { $0 }, id: \.self) { badge in
            let size = squareSize * 0.46
            let dx = badge.corner == .topTrailing ? squareSize * 0.33 : -squareSize * 0.33
            let x = centerX(for: badge.square, squareSize: squareSize) + dx
            let y = centerY(for: badge.square, squareSize: squareSize) - squareSize * 0.33
            badgeContent(badge.kind, size: size)
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(Circle().fill(badge.kind.color))
                .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 1.5))
                .position(x: x, y: y)
                .allowsHitTesting(false)
                // выпрыгивает на месте: масштаб вокруг самого значка, а не центра доски
                .transition(.scale(scale: 0.4, anchor: unitPoint(x: x, y: y, squareSize: squareSize))
                    .combined(with: .opacity))
        }
        }
        // значок выпрыгивает пружиной (раньше переход был, а анимации не было)
        .animation(BoardMotion.badgePop, value: [presenter.badge, presenter.secondaryBadge])
    }

    /// Щит immortal-фигуры: слева сверху над фигурой, поверх неё
    private func shieldLayer(squareSize: CGFloat) -> some View {
        ZStack {
            ForEach(presenter.shieldSquares.sorted { ($0.row, $0.col) < ($1.row, $1.col) }, id: \.self) { square in
                Image("shield", bundle: .module)
                    .resizable()
                    .scaledToFit()
                    .frame(width: squareSize * 0.46, height: squareSize * 0.46)
                    .position(
                        x: centerX(for: square, squareSize: squareSize) - squareSize * 0.3,
                        y: centerY(for: square, squareSize: squareSize) - squareSize * 0.3
                    )
                    .allowsHitTesting(false)
                    .transition(.scale(scale: 0.4, anchor: unitPoint(
                        x: centerX(for: square, squareSize: squareSize) - squareSize * 0.3,
                        y: centerY(for: square, squareSize: squareSize) - squareSize * 0.3, squareSize: squareSize))
                        .combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: presenter.shieldSquares)
    }

    @ViewBuilder
    private func badgeContent(_ kind: BoardBadgeKind, size: CGFloat) -> some View {
        if let image = kind.systemImage {
            Image(systemName: image)
                .font(.system(size: size * 0.5, weight: .bold))
        } else {
            Text(kind.symbol)
                .font(.system(size: size * 0.55, weight: .heavy, design: .rounded))
        }
    }

    @ViewBuilder
    private func annotationsLayer(squareSize: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(presenter.markedSquares), id: \.self) { square in
                Rectangle()
                    .fill((presenter.markColor ?? theme.arrowColor).opacity(AnnotationStyle.opacity))
                    .frame(width: squareSize, height: squareSize)
                    .position(
                        x: centerX(for: square, squareSize: squareSize),
                        y: centerY(for: square, squareSize: squareSize)
                    )
            }

            ForEach(Array(presenter.arrows)) { arrow in
                arrowView(from: arrow.from, to: arrow.to, squareSize: squareSize)
            }

            if let from = presenter.drawingFrom,
               let to = presenter.drawingTo,
               from != to {
                arrowView(from: from, to: to, squareSize: squareSize)
                    .animation(.easeOut(duration: 0.09), value: to)
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Analysis

    /// Тело стрелки лежит под фигурами, как и ручные стрелки.
    private func analysisArrowsLayer(squareSize: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(presenter.analysisArrows) { arrow in
                DrawnArrowView(
                    start: center(of: arrow.from, squareSize: squareSize),
                    end: center(of: arrow.to, squareSize: squareSize),
                    thickness: squareSize * AnalysisArrowStyle.thicknessFactor(rank: arrow.rank),
                    squareSize: squareSize,
                    color: AnalysisArrowStyle.color(rank: arrow.rank, theme: theme),
                    outline: theme.arrowOutline
                )
                .transition(.opacity)
            }
        }
        .allowsHitTesting(false)
        // стрелка прорисовывается от фигуры к клетке и гаснет плавно (28.11,
        // по референсу), а не появляется и пропадает рывком
        .animation(BoardMotion.arrowFade, value: presenter.analysisArrows.map(\.id))
    }

    /// Пилюли с оценкой — поверх фигур, иначе их не прочесть.
    private func analysisPillsLayer(squareSize: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(presenter.analysisArrows) { arrow in
                if let label = arrow.label {
                    let start = center(of: arrow.from, squareSize: squareSize)
                    let end = center(of: arrow.to, squareSize: squareSize)

                    Text(label)
                        .font(.system(size: squareSize * 0.26, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.black.opacity(0.85))
                        .padding(.horizontal, squareSize * 0.12)
                        .padding(.vertical, squareSize * 0.04)
                        .background(Capsule().fill(Color.white.opacity(0.92)))
                        .overlay(
                            Capsule().strokeBorder(
                                AnalysisArrowStyle.color(rank: arrow.rank, theme: theme),
                                lineWidth: 1.5
                            )
                        )
                        .position(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
                        .transition(.opacity)
                }
            }
        }
        .allowsHitTesting(false)
        .animation(BoardMotion.arrowFade, value: presenter.analysisArrows.map(\.id))
    }

    private func center(of square: Square, squareSize: CGFloat) -> CGPoint {
        CGPoint(
            x: centerX(for: square, squareSize: squareSize),
            y: centerY(for: square, squareSize: squareSize)
        )
    }

    // MARK: - Pieces

    private func pieceImage(_ piece: Piece, squareSize: CGFloat) -> some View {
        Image("\(theme.pieceSet)-\(piece.color.rawValue)-\(piece.type.rawValue)", bundle: .module)
            .resizable()
            .scaledToFit()
            .frame(width: squareSize * 0.95, height: squareSize)
            .rotationEffect(rotation(for: piece.color))
    }

    private func rotation(for color: PieceColor) -> Angle {
        presenter.rotatesBlackPieces && color == .black ? .degrees(180) : .zero
    }

    private func arrowView(from: Square, to: Square, squareSize: CGFloat) -> some View {
        ArrowShape(
            start: CGPoint(
                x: centerX(for: from, squareSize: squareSize),
                y: centerY(for: from, squareSize: squareSize)
            ),
            end: CGPoint(
                x: centerX(for: to, squareSize: squareSize),
                y: centerY(for: to, squareSize: squareSize)
            ),
            thickness: squareSize * 0.22,
            headLength: squareSize * 0.42,
            headWidth: squareSize * 0.55
        )
        .arrowFill(theme.arrowColor.opacity(AnnotationStyle.opacity),
                   outline: theme.arrowOutline, squareSize: squareSize)
    }

    // MARK: - Gesture

    private func boardGesture(squareSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard !presenter.isPromoting else { return }
                let square = square(at: value.location, squareSize: squareSize)

                if presenter.drawMode {
                    if presenter.drawingFrom == nil {
                        if let square { presenter.drawBegan(on: square) }
                    } else {
                        presenter.drawChanged(over: square)
                    }
                    return
                }

                if presenter.draggingFrom == nil, value.translation == .zero {
                    if let square { presenter.dragBegan(on: square) }
                    return
                }
                presenter.dragChanged(
                    translation: value.translation,
                    over: square,
                    startedOn: self.square(at: value.startLocation, squareSize: squareSize)
                )
            }
            .onEnded { value in
                guard !presenter.isPromoting else { return }

                if presenter.drawMode {
                    presenter.drawEnded()
                    return
                }
                presenter.dragEnded(
                    at: square(at: value.location, squareSize: squareSize),
                    startedOn: square(at: value.startLocation, squareSize: squareSize)
                )
            }
    }

    // MARK: - Geometry

    /// Точка на доске в долях её стороны — опора для масштаба слоёв во всю доску
    private func unitPoint(x: CGFloat, y: CGFloat, squareSize: CGFloat) -> UnitPoint {
        let side = squareSize * 8
        guard side > 0 else { return .center }
        return UnitPoint(x: x / side, y: y / side)
    }

    private func centerX(for square: Square, squareSize: CGFloat) -> CGFloat {
        let col = presenter.isFlipped ? 7 - square.col : square.col
        return (CGFloat(col) + 0.5) * squareSize
    }

    private func centerY(for square: Square, squareSize: CGFloat) -> CGFloat {
        let row = presenter.isFlipped ? square.row : 7 - square.row
        return (CGFloat(row) + 0.5) * squareSize
    }

    private func square(at point: CGPoint, squareSize: CGFloat) -> Square? {
        let rawCol = Int(floor(point.x / squareSize))
        let rawRow = Int(floor(point.y / squareSize))
        guard (0..<8).contains(rawCol), (0..<8).contains(rawRow) else { return nil }

        let col = presenter.isFlipped ? 7 - rawCol : rawCol
        let row = presenter.isFlipped ? rawRow : 7 - rawRow
        return Square(row: row, col: col)
    }

    // MARK: - Helpers

    private var displayRows: [Int] {
        presenter.isFlipped ? Array(0..<8) : Array((0..<8).reversed())
    }

    private var displayCols: [Int] {
        presenter.isFlipped ? Array((0..<8).reversed()) : Array(0..<8)
    }

    private var sortedPieces: [(id: UUID, square: Square)] {
        presenter.pieceIDs
            .map { (id: $0.value, square: $0.key) }
            .sorted { $0.id.uuidString < $1.id.uuidString }
    }

    private func isLastMoveSquare(_ square: Square) -> Bool {
        guard let move = presenter.lastMove else { return false }
        return square == move.from || square == move.to
    }
}

// MARK: - Preview

/// Простейший источник данных: обычная партия, ходы за обе стороны.
/// Живёт в ChessUI только ради превью — фичи реализуют BoardDataSource сами.
@Observable
final class PreviewBoardDataSource: BoardDataSourceProtocol {
    private let game = ChessGame()
    let presenter = BoardPresenter()

    init() {
        presenter.dataSource = self
        presenter.didApplyMove(nil)
    }

    var position: Position { game.position }

    func legalTargets(from square: Square) -> Set<Square> {
        game.allLegalMoves[square] ?? []
    }

    func handleMoveIntent(from: Square, to: Square, promotion: PieceType?) {
        guard game.makeMove(from: from, to: to, promotion: promotion),
              let move = game.moveHistory.last else { return }
        presenter.didApplyMove(move)
    }
}

#Preview {
    let source = PreviewBoardDataSource()
    return BoardView(presenter: source.presenter)
}

/// Стрелка анализа, которая прорисовывается от начала к концу при появлении
struct DrawnArrowView: View {
    let start: CGPoint
    let end: CGPoint
    let thickness: CGFloat
    let squareSize: CGFloat
    let color: Color
    let outline: Bool
    @State private var drawn = false

    var body: some View {
        ArrowShape(
            start: start,
            end: drawn ? end : CGPoint(x: start.x + (end.x - start.x) * 0.08, y: start.y + (end.y - start.y) * 0.08),
            thickness: thickness,
            headLength: squareSize * 0.42,
            headWidth: squareSize * 0.55
        )
        .arrowFill(color, outline: outline, squareSize: squareSize)
        .onAppear {
            withAnimation(BoardMotion.arrowDraw) { drawn = true }
        }
    }
}
