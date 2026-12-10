//
//  BoardDataSource.swift
//  ChessUI
//
//  Created by Anton Angel on 09/09/2026.
//


import ChessCore

/// Что фича обязана предоставить доске, чтобы та могла её отрисовать
/// и корректно обработать касания. Доска ничего не решает сама.
@MainActor
public protocol BoardDataSourceProtocol: AnyObject {

    /// Позиция для отрисовки
    var position: Position { get }

    /// Можно ли сейчас взаимодействовать с доской
    /// (false во время хода бота, анимации, показа результата)
    var canInteract: Bool { get }

    /// Можно ли выбрать фигуру на этой клетке
    func canSelect(_ square: Square) -> Bool

    /// Куда может пойти фигура с этой клетки — для подсветки
    func legalTargets(from square: Square) -> Set<Square>

    /// Пользователь хочет сходить. Что с этим делать — решает фича.
    func handleMoveIntent(from: Square, to: Square, promotion: PieceType?)

    /// Касание клетки (не перетаскивание). Нужно урокам вроде «найди клетку e4»,
    /// где выбирать нечего: ответ — сама клетка. Вызывается, только если
    /// `canInteract`; остальным фичам реализовывать не нужно.
    func didTap(_ square: Square)
}

@MainActor
public extension BoardDataSourceProtocol {

    var canInteract: Bool { true }

    func didTap(_ square: Square) {}

    /// По умолчанию выбирать можно фигуру той стороны, чей ход
    func canSelect(_ square: Square) -> Bool {
        guard let piece = position.board[square] else { return false }
        return piece.color == position.sideToMove
    }

    /// Ведёт ли ход к превращению — выводится из позиции,
    /// фиче переопределять обычно не нужно
    func requiresPromotion(from: Square, to: Square) -> Bool {
        guard let piece = position.board[from], piece.type == .pawn else { return false }
        return to.row == (piece.color == .white ? 7 : 0)
    }
}
