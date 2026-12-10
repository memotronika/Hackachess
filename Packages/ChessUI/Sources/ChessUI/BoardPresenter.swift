//
//  BoardPresenter.swift
//  ChessUI
//
//  Created by Anton Angel on 09/09/2026.
//

//
//  BoardPresenter.swift
//  ChessUI
//

import ChessCore
import SwiftUI

@MainActor
@Observable public final class BoardPresenter {

    public weak var dataSource: BoardDataSourceProtocol?

    // MARK: - Presentation state

    public private(set) var selectedSquare: Square?
    public private(set) var highlightedMoves: Set<Square> = []
    public private(set) var pieceIDs: [Square: UUID] = [:]

    /// Растёт на каждое изменение расстановки.
    ///
    /// Нужен анимации вместо самого словаря: сравнивать на каждой
    /// перерисовке словарь из тридцати двух записей дороже, чем число,
    /// а меняются они всегда вместе.
    public private(set) var boardRevision: Int = 0

    /// Клетка короля, стоящего под шахом. nil — шаха нет.
    /// Считается один раз после хода: вычислять это на лету нельзя,
    /// SwiftUI не замечает мутацию позиции внутри ChessGame.
    public private(set) var checkedKingSquare: Square?

    /// Значок оценки хода на клетке. Ставит и снимает фича.
    public private(set) var badge: BoardBadge?

    /// Второй значок у того же хода — слева сверху (в тренировке дебютов:
    /// «книжный» рядом с оценкой движка). Снимается вместе с `badge`.
    public private(set) var secondaryBadge: BoardBadge?

    /// Объекты на клетках — звёзды и препятствия. Ставит и снимает фича;
    /// на расстановку фигур и идентификаторы не влияют.
    public private(set) var objects: [Square: BoardObject] = [:]

    /// Клетки, над фигурами которых рисуется щит (immortal piece — фигура рядом
    /// с королём, которую король не может взять, потому что её защищают).
    /// Ставит и снимает фича; на расстановку фигур не влияет.
    public private(set) var shieldSquares: Set<Square> = []

    /// Стрелки анализа от движка. Ставит и снимает фича; при любой смене
    /// позиции снимаются сами — стрелка старой позиции на новой лжёт.
    public private(set) var analysisArrows: [AnalysisArrow] = []

    /// Последний применённый ход — для подсветки клеток.
    /// Хранится здесь, а не читается из фичи: ChessGame — класс,
    /// и SwiftUI не замечает мутацию его истории.
    public private(set) var lastMove: Move?
    public var isFlipped: Bool = false
    /// Чёрные фигуры повёрнуты на 180° — для игры вдвоём, когда соперник
    /// сидит напротив
    public var rotatesBlackPieces: Bool = false

    // MARK: - Drag state

    public private(set) var draggingFrom: Square?
    public private(set) var dragOffset: CGSize = .zero
    /// 1 — фигура «поднята» пальцем (увеличена и сдвинута вверх), 0 — лежит на клетке.
    /// Нужна, чтобы при отмене хода фигура плавно вернулась и опустилась.
    public private(set) var dragLift: CGFloat = 0
    /// Когда начался последний ход — значки ждут, пока он доедет
    @ObservationIgnored private var lastMoveAt = Date.distantPast
    @ObservationIgnored private var pendingBadges: Task<Void, Never>?
    /// Клетка, куда фигуру только что отпустили пальцем (ход ещё не применён)
    private var pendingDrop: Square?
    /// Клетка последнего хода, сделанного перетаскиванием: фигура на ней
    /// появляется «садясь» из поднятой
    public private(set) var droppedSquare: Square?
    public private(set) var hoveredSquare: Square?

    private var dragDidStart = false
    private let dragThreshold: CGFloat = 5

    // MARK: - Annotations

    public var drawMode: Bool = false
    public private(set) var arrows: Set<BoardArrow> = []
    public private(set) var markedSquares: Set<Square> = []

    /// Цвет подсветки клеток. nil — цвет стрелок из темы доски;
    /// уроки задают свой, чтобы подсветка не зависела от настроек.
    public var markColor: Color?
    public private(set) var drawingFrom: Square?
    public private(set) var drawingTo: Square?

    // MARK: - Promotion

    public private(set) var pendingPromotion: (from: Square, to: Square)?
    public var isPromoting: Bool { pendingPromotion != nil }

    public var promotionColor: PieceColor? {
        guard let pending = pendingPromotion else { return nil }
        return dataSource?.position.board[pending.from]?.color
    }

    // MARK: - Init

    public init(dataSource: BoardDataSourceProtocol? = nil) {
        self.dataSource = dataSource
        rebuildIDs()
    }

    // MARK: - Синхронизация с фичей

    /// Фича вызывает это после применения хода.
    /// nil — позиция сменилась целиком (undo, новая партия, загрузка FEN).
    /// Значок появляется, только когда ход доехал (28.11: значок выскакивал
    /// на клетке, пока фигура ещё ехала к ней); снять — сразу
    public func showBadge(_ badge: BoardBadge?, secondary: BoardBadge? = nil) {
        pendingBadges?.cancel()
        pendingBadges = nil
        let wait = BoardMotion.moveDuration + BoardMotion.badgeSettle - Date().timeIntervalSince(lastMoveAt)
        guard wait > 0.01, badge != nil || secondary != nil else {
            self.badge = badge
            self.secondaryBadge = secondary
            return
        }
        self.badge = nil
        self.secondaryBadge = nil
        pendingBadges = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard let self, !Task.isCancelled else { return }
            self.badge = badge
            self.secondaryBadge = secondary
            self.pendingBadges = nil
        }
    }

    /// Заменяет объекты на клетках целиком. Пустой словарь снимает их.
    public func showObjects(_ objects: [Square: BoardObject]) {
        self.objects = objects
    }

    /// Заменяет щиты immortal-фигур целиком. Пустое множество снимает их.
    public func showShields(_ squares: Set<Square>) {
        shieldSquares = squares
    }

    /// Заменяет стрелки анализа целиком. Пустой массив снимает их.
    public func showAnalysisArrows(_ arrows: [AnalysisArrow]) {
        analysisArrows = arrows
    }

    public func didApplyMove(_ move: Move?) {
        // фигуру отпустили на этой клетке — она садится из поднятой
        droppedSquare = move?.to == pendingDrop ? pendingDrop : nil
        pendingDrop = nil
        boardRevision += 1
        lastMove = move
        analysisArrows = []
        // значки прошлого хода уходят сразу, новые — когда ход доедет
        pendingBadges?.cancel()
        pendingBadges = nil
        badge = nil
        secondaryBadge = nil
        lastMoveAt = move == nil ? .distantPast : Date()

        guard let move else {
            rebuildIDs()
            clearSelection()
            refreshCheckState()
            return
        }
        transferIDs(for: move)
        arrows.remove(BoardArrow(from: move.from, to: move.to))
        clearSelection()

        let mated = refreshCheckState()
        BoardSoundPlayer.shared.play(sound(for: move, mate: mated))
        BoardHapticPlayer.shared.play(haptic(for: move, mate: mated))
    }

    /// Пересобирает состояние под текущую позицию, не считая её следствием
    /// хода: без переноса идентификаторов, без звука.
    ///
    /// Нужен там, где позиция меняется скачком — откат хода, восстановление
    /// отложенной партии, перемотка. `lastMove` передаётся отдельно, потому
    /// что вывести его из позиции нельзя.
    public func resetBoard(lastMove move: Move? = nil) {
        boardRevision += 1
        lastMove = move
        badge = nil
        secondaryBadge = nil
        analysisArrows = []
        rebuildIDs()
        clearSelection()
        refreshCheckState()
    }

    /// Откат хода с анимацией: фигуры едут назад по тем же идентификаторам,
    /// а съеденная фигура появляется на своём месте.
    ///
    /// Вызывать после того, как фича уже отменила ход в своей позиции.
    /// `previous` — ход, который теперь считается последним.
    public func didUndoMove(_ move: Move, lastMove previous: Move?) {
        boardRevision += 1
        lastMove = previous
        pendingBadges?.cancel()
        pendingBadges = nil
        badge = nil
        secondaryBadge = nil
        // фигура едет назад — значок прошлого хода ждёт, пока доедет
        lastMoveAt = Date()
        analysisArrows = []
        restoreIDs(for: move)
        clearSelection()
        refreshCheckState()
        BoardSoundPlayer.shared.play(.move)
        BoardHapticPlayer.shared.play(.move)
    }

    /// Меняет подсветку последнего хода, не трогая фигуры: позиция
    /// та же, просто источник данных стал другим
    public func showLastMove(_ move: Move?) {
        lastMove = move
    }

    // MARK: - Шах и мат

    /// Обновляет клетку шаха. Возвращает true, если это мат.
    @discardableResult
    private func refreshCheckState() -> Bool {
        guard let position = dataSource?.position else {
            checkedKingSquare = nil
            return false
        }

        let side = position.sideToMove
        guard CheckDetector.isChecked(color: side, board: position.board) else {
            checkedKingSquare = nil
            return false
        }

        checkedKingSquare = CheckDetector.findKing(color: side, board: position.board)
        return !sideToMoveHasMoves()
    }

    /// Есть ли у стороны, чей ход, хоть один ответ.
    /// Спрашиваем у фичи через её же контракт, чтобы не дублировать правила.
    private func sideToMoveHasMoves() -> Bool {
        guard let dataSource else { return true }
        let position = dataSource.position

        for row in 0..<8 {
            for col in 0..<8 {
                guard let square = Square(row: row, col: col),
                      let piece = position.board[square],
                      piece.color == position.sideToMove else { continue }
                if !dataSource.legalTargets(from: square).isEmpty { return true }
            }
        }
        return false
    }

    /// Мат важнее шаха, шах важнее характера хода.
    private func sound(for move: Move, mate: Bool) -> BoardSound {
        if mate { return .mate }
        if checkedKingSquare != nil { return .check }

        switch move.flag {
        case .castleKingside, .castleQueenside: return .castle
        case .promotion:                        return .promotion
        default:                                return move.capturedPiece == nil ? .move : .capture
        }
    }

    /// Тот же приоритет, что и у звука: мат, шах, потом характер хода.
    private func haptic(for move: Move, mate: Bool) -> BoardHaptic {
        if mate { return .mate }
        if checkedKingSquare != nil { return .check }

        switch move.flag {
        case .castleKingside, .castleQueenside: return .castle
        case .promotion:                        return .promotion
        default:                                return move.capturedPiece == nil ? .move : .capture
        }
    }

    // MARK: - Identity

    private func rebuildIDs() {
        guard let board = dataSource?.position.board else {
            pieceIDs = [:]
            return
        }
        var ids: [Square: UUID] = [:]
        for row in 0..<8 {
            for col in 0..<8 {
                guard let square = Square(row: row, col: col) else { continue }
                if board[square] != nil { ids[square] = UUID() }
            }
        }
        pieceIDs = ids
    }

    private func transferIDs(for move: Move) {
        var ids = pieceIDs

        if let capturedSquare = move.capturedSquare {
            ids[capturedSquare] = nil
        }
        ids[move.to] = ids[move.from]
        ids[move.from] = nil

        if move.flag == .castleKingside || move.flag == .castleQueenside {
            let row = move.from.row
            let rookDestFile = move.flag == .castleKingside ? 5 : 3
            if let rookFrom = vacatedRookSquare(row: row, kingside: move.flag == .castleKingside),
               let rookTo = Square(row: row, col: rookDestFile) {
                ids[rookTo] = ids[rookFrom]
                ids[rookFrom] = nil
            }
        }

        pieceIDs = ids
    }

    /// Обратное к `transferIDs`: ход уже отменён в позиции фичи, а
    /// идентификаторы ещё стоят так, будто он сделан.
    private func restoreIDs(for move: Move) {
        var ids = pieceIDs

        ids[move.from] = ids[move.to]
        ids[move.to] = nil

        if let capturedSquare = move.capturedSquare {
            ids[capturedSquare] = UUID()
        }

        if move.flag == .castleKingside || move.flag == .castleQueenside,
           let board = dataSource?.position.board,
           let rookTo = Square(row: move.from.row, col: move.flag == .castleKingside ? 5 : 3) {
            // ладья стоит на конечной клетке, а в отменённой позиции она на своей:
            // исходная клетка — та, где ладья есть, а идентификатора нет
            for file in 0..<8 {
                guard let square = Square(row: move.from.row, col: file),
                      square != rookTo,
                      ids[square] == nil,
                      let piece = board[square],
                      piece.type == .rook,
                      piece.color == move.movingPiece.color else { continue }
                ids[square] = ids[rookTo]
                ids[rookTo] = nil
                break
            }
        }

        pieceIDs = ids
    }

    private func vacatedRookSquare(row: Int, kingside: Bool) -> Square? {
        guard let board = dataSource?.position.board else { return nil }
        let files = kingside ? Array(5..<8) : Array(0...3)
        for file in files {
            guard let square = Square(row: row, col: file) else { continue }
            if pieceIDs[square] != nil, board[square] == nil { return square }
        }
        return nil
    }

    // MARK: - Tap

    public func handleTap(on square: Square) {
        guard let dataSource, dataSource.canInteract else { return }
        dataSource.didTap(square)

        if let selectedSquare {
            if highlightedMoves.contains(square) {
                requestMove(from: selectedSquare, to: square)
            } else if !select(square) {
                clearSelection()
            }
        } else {
            select(square)
        }
    }

    // MARK: - Drag

    public func dragBegan(on square: Square) {
        guard let dataSource, dataSource.canInteract else { return }
        guard draggingFrom == nil, !dragDidStart else { return }
        if selectedSquare != nil, highlightedMoves.contains(square) { return }
        select(square)
    }

    /// `startSquare` — клетка, где палец коснулся доски. Фигуру тащим, только
    /// если касание было на ней самой: жест, начатый с точки возможного хода
    /// (или с пустой клетки), выбранную фигуру не двигает (Антон, 10.11).
    public func dragChanged(translation: CGSize, over square: Square?, startedOn startSquare: Square? = nil) {
        guard let dataSource, dataSource.canInteract else { return }

        if !dragDidStart {
            let distance = max(abs(translation.width), abs(translation.height))
            guard distance > dragThreshold, let selectedSquare else { return }
            if let startSquare, startSquare != selectedSquare { return }
            dragDidStart = true
            draggingFrom = selectedSquare
            dragLift = 1
        }

        guard draggingFrom != nil else { return }
        dragOffset = translation
        hoveredSquare = square
    }

    /// Жест без перетаскивания фигуры — тап по клетке, где палец отпустили.
    /// Смахнули с одной клетки на другую (например, начали с точки хода) —
    /// это не тап: ничего не делаем.
    public func dragEnded(at square: Square?, startedOn startSquare: Square? = nil) {
        defer {
            dragDidStart = false
            hoveredSquare = nil
        }

        guard let from = draggingFrom else {
            if let square, startSquare == nil || startSquare == square { handleTap(on: square) }
            return
        }

        if let square, highlightedMoves.contains(square) {
            draggingFrom = nil
            dragLift = 0
            dragOffset = .zero
            pendingDrop = square
            requestMove(from: from, to: square)
        } else {
            // Фигура возвращается на место и опускается, и только потом
            // снова становится обычной фигурой на доске.
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8), completionCriteria: .logicallyComplete) {
                dragOffset = .zero
                dragLift = 0
            } completion: { [weak self] in
                guard let self, !self.dragDidStart, self.dragOffset == .zero else { return }
                self.draggingFrom = nil
            }
            clearSelection()
        }
    }

    // MARK: - Move intent

    private func requestMove(from: Square, to: Square) {
        guard let dataSource else { return }

        if dataSource.requiresPromotion(from: from, to: to) {
            pendingPromotion = (from: from, to: to)
            return
        }

        dataSource.handleMoveIntent(from: from, to: to, promotion: nil)
    }

    public func completePromotion(with type: PieceType) {
        guard let pending = pendingPromotion else { return }
        pendingPromotion = nil
        dataSource?.handleMoveIntent(from: pending.from, to: pending.to, promotion: type)
    }

    public func cancelPromotion() {
        pendingPromotion = nil
        clearSelection()
    }

    // MARK: - Selection

    @discardableResult
    private func select(_ square: Square) -> Bool {
        guard let dataSource, dataSource.canSelect(square) else {
            clearSelection()
            return false
        }
        selectedSquare = square
        highlightedMoves = dataSource.legalTargets(from: square)
        return true
    }

    public func clearSelection() {
        selectedSquare = nil
        highlightedMoves = []
    }

    // MARK: - Drawing

    public func drawBegan(on square: Square) {
        drawingFrom = square
        drawingTo = square
    }

    public func drawChanged(over square: Square?) {
        guard drawingFrom != nil, let square else { return }
        drawingTo = square
    }

    public func drawEnded() {
        defer {
            drawingFrom = nil
            drawingTo = nil
        }
        guard let from = drawingFrom, let to = drawingTo else { return }

        if from == to {
            if markedSquares.contains(from) { markedSquares.remove(from) }
            else { markedSquares.insert(from) }
        } else {
            let arrow = BoardArrow(from: from, to: to)
            if arrows.contains(arrow) { arrows.remove(arrow) }
            else { arrows.insert(arrow) }
        }
    }
    /// Рисует стрелку не рукой пользователя, а по просьбе фичи —
    /// так показывается подсказка. Снимается она сама на следующем ходу:
    /// didApplyMove убирает стрелку сыгранного хода.
    public func addArrow(from: Square, to: Square) {
        arrows.insert(BoardArrow(from: from, to: to))
    }

    /// Подсвечивает клетку по просьбе фичи — так работает первая ступень
    /// подсказки в задачах. Снимается `clearAnnotations()`.
    public func markSquare(_ square: Square) {
        markedSquares.insert(square)
    }

//MARK: - CHECKED
    public func clearAnnotations() {
        arrows.removeAll()
        markedSquares.removeAll()
    }

    public func toggleDrawMode() {
        drawMode.toggle()
        drawingFrom = nil
        drawingTo = nil
        clearSelection()
    }

    public func flip() {
        isFlipped.toggle()
    }
}
