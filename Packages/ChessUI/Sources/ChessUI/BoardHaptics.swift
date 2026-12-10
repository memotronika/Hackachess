//
//  BoardHaptics.swift
//  ChessUI
//

import ChessCore
import UIKit

/// Хаптик доски. Какой отклик дать, решает презентер по сделанному ходу
/// и состоянию позиции — так же, как со звуком.
public enum BoardHaptic: Sendable {
    case move
    case capture
    case castle
    case promotion
    case check
    case mate
}

@MainActor
public final class BoardHapticPlayer {

    public static let shared = BoardHapticPlayer()

    /// Выключается в настройках. Пока просто флаг.
    public var isEnabled = true

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let notification = UINotificationFeedbackGenerator()

    private init() {}

    public func play(_ haptic: BoardHaptic) {
        guard isEnabled else { return }

        switch haptic {
        case .move:      light.impactOccurred()
        case .capture:   rigid.impactOccurred()
        case .castle:    medium.impactOccurred()
        case .promotion: notification.notificationOccurred(.success)
        case .check:     notification.notificationOccurred(.warning)
        case .mate:      notification.notificationOccurred(.error)
        }
    }

    /// Будит тактильный движок заранее: первый вызов без prepare()
    /// приходит с задержкой — ровно на первом ходу партии.
    public func preload() {
        light.prepare()
        medium.prepare()
        rigid.prepare()
        notification.prepare()
    }
}
