//
//  ChessGame.swift
//  ChessCore
//
//  Created by Anton Angel on 28/08/2026.
//
import Foundation

public final class ChessGame {

    /// Присваивание позиции сбрасывает разобранные ходы — это единственное
    /// место, где они устаревают, поэтому сброс висит здесь, а не
    /// раскидан по методам.
    public private(set) var position: Position {
        didSet {
            cachedLegalMoves = nil
            cachedIsCheck = nil
        }
    }

    public private(set) var moveHistory: [Move] = []
    private var positionHistory: [Position] = []
    public private(set) var sanHistory: [String] = []

    /// Разбор легальных ходов для текущей позиции.
    ///
    /// Без запоминания он пересчитывался на каждое обращение, а обращений
    /// на один ход выходило много: подсветка ходов спрашивает его для
    /// каждой клетки, проверка мата — дважды, проверка пата — ещё раз.
    /// Один пересчёт перебирает 64 клетки и для каждого возможного хода
    /// копирует доску, так что разница заметна глазом.
    private var cachedLegalMoves: [Square: Set<Square>]?
    private var cachedIsCheck: Bool?

    public init(position: Position = Position(board: .classicStart(), sideToMove: .white)) {
        self.position = position
    }
    
    public convenience init(fen: String) throws {
        self.init(position: try FEN.parse(fen))
    }

    public convenience init(chess960 number: Int) {
        self.init(position: Chess960.position(number: number))
    }

    public var fen: String {
        FEN.string(from: position)
    }
    
    

    // Собрать полноценный Move (с учётом взятия/en passant/промоушена) для хода from->to
    public func buildMove(from: Square, to: Square, promotion: PieceType? = nil) -> Move? {
        guard let piece = position.board[from] else { return nil }
        let legal = MoveValidator.legalMoves(from: from, board: position.board, enPassantTarget: position.enPassantTarget, castlingRights: position.castlingRights)
        guard legal.contains(to) else { return nil }

        let direction = piece.color == .white ? 1 : -1
        let isDoublePawnPush = piece.type == .pawn && abs(to.row - from.row) == 2

        // en passant: пешка идёт по диагонали на пустую клетку == enPassantTarget
        if piece.type == .pawn, to.col != from.col, position.board[to] == nil, to == position.enPassantTarget {
            let capturedSquare = Square(row: from.row, col: to.col)!
            return Move(from: from, to: to, movingPiece: piece,
                        capturedPiece: position.board[capturedSquare], capturedSquare: capturedSquare,
                        flag: .enPassant)
        }
        if piece.type == .king, abs(to.col - from.col) == 2 {
            let side: CastleSide = to.col > from.col ? .kingside : .queenside
            let flag: MoveFlag = side == .kingside ? .castleKingside : .castleQueenside
            return Move(from: from, to: to, movingPiece: piece, flag: flag)
        }

        let capturedPiece = position.board[to]
        let flag: MoveFlag
        if piece.type == .pawn, to.row == (piece.color == .white ? 7 : 0) {
            flag = .promotion(promotion ?? .queen)
        } else if isDoublePawnPush {
            flag = .doublePawnPush
        } else {
            flag = .normal
        }

        return Move(from: from, to: to, movingPiece: piece,
                    capturedPiece: capturedPiece, capturedSquare: capturedPiece != nil ? to : nil,
                    flag: flag)
    }
    
    @discardableResult
    public func undo() -> Bool {
        guard let previous = positionHistory.popLast() else { return false }
        position = previous
        moveHistory.removeLast()
        sanHistory.removeLast()  

        return true
    }

    @discardableResult
    public func makeMove(from: Square, to: Square, promotion: PieceType? = nil) -> Bool {
        guard let move = buildMove(from: from, to: to, promotion: promotion) else { return false }
        positionHistory.append(position)
        let san = SAN.string(for: move, in: position)
        apply(move)
        moveHistory.append(move)
        sanHistory.append(san)
        return true
    }
    
    @discardableResult
    public func makeMove(san: String) -> Bool {
        let normalized = san.trimmingCharacters(in: CharacterSet(charactersIn: "+#!?"))

        for (from, targets) in allLegalMoves {
            for to in targets {
                // промоушен: перебрать варианты фигуры
                let promotions: [PieceType?] = normalized.contains("=")
                    ? [.queen, .rook, .bishop, .knight]
                    : [nil]

                for promo in promotions {
                    guard let move = buildMove(from: from, to: to, promotion: promo) else { continue }
                    let candidate = SAN.string(for: move, in: position)
                        .trimmingCharacters(in: CharacterSet(charactersIn: "+#!?"))
                    if candidate == normalized {
                        return makeMove(from: from, to: to, promotion: promo)
                    }
                }
            }
        }
        return false
    }

    public func loadPGN(_ pgn: String) -> Bool {
        let parsed = PGN.parse(pgn)

        if let fen = parsed.tags["FEN"], let startPosition = try? FEN.parse(fen) {
            position = startPosition
            moveHistory.removeAll()
            sanHistory.removeAll()
            positionHistory.removeAll()
        }

        for san in parsed.sanMoves {
            guard makeMove(san: san) else { return false }
        }
        return true
    }

    private func apply(_ move: Move) {
        let color = move.movingPiece.color

        if let capturedSquare = move.capturedSquare {
            position.board[capturedSquare] = nil
        }
        position.board[move.from] = nil

        let finalPiece: Piece
        if case .promotion(let type) = move.flag {
            finalPiece = Piece(color: color, type: type)
        } else {
            finalPiece = move.movingPiece
        }
        position.board[move.to] = finalPiece

        // рокировка — переставить ладью
        if move.flag == .castleKingside || move.flag == .castleQueenside {
            let side: CastleSide = move.flag == .castleKingside ? .kingside : .queenside
            if let rookFile = position.castlingRights.rookFile(for: color, side: side) {
                let row = move.from.row
                let rookFrom = Square(row: row, col: rookFile)!
                let rookToFile = side == .kingside ? 5 : 3
                let rookTo = Square(row: row, col: rookToFile)!
                position.board[rookFrom] = nil
                position.board[rookTo] = Piece(color: color, type: .rook)
            }
        }

        // обновление прав рокировки.
        // Ладья, с которой связано право, стоит на домашней горизонтали, поэтому
        // одной вертикали мало: другая ладья на той же вертикали (после превращения
        // пешки или рейда) права не держит, и её ход или потеря их не снимают.
        let homeRow = Self.homeRow(for: color)
        let opponentHomeRow = Self.homeRow(for: color.oppositeColor)

        if move.movingPiece.type == .king {
            position.castlingRights.revokeAll(for: color)
        }
        if move.movingPiece.type == .rook, move.from.row == homeRow {
            if move.from.col == position.castlingRights.rookFile(for: color, side: .kingside) {
                position.castlingRights.revokeKingside(for: color)
            } else if move.from.col == position.castlingRights.rookFile(for: color, side: .queenside) {
                position.castlingRights.revokeQueenside(for: color)
            }
        }
        if let captured = move.capturedPiece, captured.type == .rook,
           let capturedSquare = move.capturedSquare, capturedSquare.row == opponentHomeRow {
            let oppColor = color.oppositeColor
            if capturedSquare.col == position.castlingRights.rookFile(for: oppColor, side: .kingside) {
                position.castlingRights.revokeKingside(for: oppColor)
            } else if capturedSquare.col == position.castlingRights.rookFile(for: oppColor, side: .queenside) {
                position.castlingRights.revokeQueenside(for: oppColor)
            }
        }

        // счётчик правила 50 ходов: ход пешки и взятие обнуляют его
        if move.movingPiece.type == .pawn || move.capturedSquare != nil || move.capturedPiece != nil {
            position.halfmoveClock = 0
        } else {
            position.halfmoveClock += 1
        }

        position.enPassantTarget = move.flag == .doublePawnPush
            ? Square(row: (move.from.row + move.to.row) / 2, col: move.from.col)
            : nil

        position.sideToMove = position.sideToMove.oppositeColor
    }
}

extension ChessGame {
    public var isCheck: Bool {
        if let cachedIsCheck { return cachedIsCheck }
        let value = CheckDetector.isChecked(color: position.sideToMove, board: position.board)
        cachedIsCheck = value
        return value
    }

    public var allLegalMoves: [Square: Set<Square>] {
        if let cachedLegalMoves { return cachedLegalMoves }
        let value = computeLegalMoves()
        cachedLegalMoves = value
        return value
    }

    private func computeLegalMoves() -> [Square: Set<Square>] {
        var result: [Square: Set<Square>] = [:]
        for row in 0..<8 {
            for col in 0..<8 {
                let square = Square(row: row, col: col)!
                guard let piece = position.board[square], piece.color == position.sideToMove else { continue }
                let moves = MoveValidator.legalMoves(from: square, board: position.board, enPassantTarget: position.enPassantTarget, castlingRights: position.castlingRights)
                if !moves.isEmpty { result[square] = moves }
            }
        }
        return result
    }

    public var isCheckmate: Bool {
        isCheck && allLegalMoves.isEmpty
    }

    public var isStalemate: Bool {
        !isCheck && allLegalMoves.isEmpty
    }

    // MARK: - Ничьи

    /// Почему партия закончилась вничью
    public enum DrawReason: Equatable, Sendable {
        case stalemate
        case insufficientMaterial
        case threefoldRepetition
        case fiftyMoveRule
    }

    /// Матовые позиции ничьей не считаются, даже если сошлись правило 50 ходов
    /// или повторение: мат важнее.
    public var drawReason: DrawReason? {
        if isCheckmate { return nil }
        if isStalemate { return .stalemate }
        if isInsufficientMaterial { return .insufficientMaterial }
        if isThreefoldRepetition { return .threefoldRepetition }
        if position.halfmoveClock >= 100 { return .fiftyMoveRule }
        return nil
    }

    public var isDraw: Bool { drawReason != nil }

    /// Ни у кого нет сил поставить мат: голые короли, король с одним легким
    /// конём или слоном, а также только слоны на полях одного цвета.
    public var isInsufficientMaterial: Bool {
        var knights = 0
        var bishopColors = Set<Int>()
        var bishops = 0

        for row in 0..<8 {
            for col in 0..<8 {
                guard let square = Square(row: row, col: col),
                      let piece = position.board[square] else { continue }
                switch piece.type {
                case .king:
                    continue
                case .knight:
                    knights += 1
                case .bishop:
                    bishops += 1
                    bishopColors.insert((row + col) % 2)
                default:
                    // пешка, ладья или ферзь — мат ещё возможен
                    return false
                }
            }
        }

        if knights == 0 && bishops == 0 { return true }
        // король и один конь
        if knights == 1 && bishops == 0 { return true }
        // только слоны, и все на полях одного цвета
        if knights == 0 && bishopColors.count == 1 { return true }
        return false
    }

    /// Та же позиция (расстановка, чей ход, права рокировки, взятие на проходе)
    /// встретилась в третий раз.
    ///
    /// Взятие на проходе считается по клетке, которую выставил ход пешки, даже
    /// если взять нечем: в редких случаях повторение засчитается на ход позже,
    /// чем по строгим правилам.
    public var isThreefoldRepetition: Bool {
        // Позиции до необратимого хода повториться не могут — смотрим только
        // последние `halfmoveClock` полуходов
        let candidates = positionHistory.suffix(position.halfmoveClock)
        guard candidates.count >= 4 else { return false }

        let key = Self.repetitionKey(position)
        var occurrences = 1
        for previous in candidates where Self.repetitionKey(previous) == key {
            occurrences += 1
            if occurrences >= 3 { return true }
        }
        return false
    }

    private static func repetitionKey(_ position: Position) -> String {
        FEN.string(from: position).split(separator: " ").prefix(4).joined(separator: " ")
    }

    /// Домашняя горизонталь стороны: нижняя у белых, верхняя у чёрных
    private static func homeRow(for color: PieceColor) -> Int {
        color == .white ? 0 : 7
    }
}
