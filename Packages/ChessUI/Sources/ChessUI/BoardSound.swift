//
//  BoardSound.swift
//  ChessUI
//

import AVFoundation
import ChessCore

/// Звуки доски. Какой именно играть, решает презентер по сделанному ходу
/// и состоянию позиции — фичам об этом думать не нужно.
public enum BoardSound: String, CaseIterable, Sendable {
    case move      = "move-self"
    case capture   = "capture"
    case castle    = "castle"
    case promotion = "promote"
    case check     = "move-check"
    case mate      = "game-end"
}

@MainActor
public final class BoardSoundPlayer {

    public static let shared = BoardSoundPlayer()

    /// Выключается в настройках. Пока просто флаг.
    public var isEnabled = true

    private var players: [BoardSound: AVAudioPlayer] = [:]
    private var sessionReady = false

    private init() {}

    public func play(_ sound: BoardSound) {
        guard isEnabled else { return }
        guard let player = player(for: sound) else { return }
        player.currentTime = 0
        player.play()
    }

    /// Прогревает плееры и поднимает аудиосессию заранее.
    ///
    /// Поднятие сессии — синхронный вызов в системный сервис, и раньше он
    /// случался на первом же ходу, ровно в тот кадр, где начинается
    /// анимация. Отсюда рывок на первом ходу партии.
    public func preload() {
        prepareSessionIfNeeded()
        for sound in BoardSound.allCases {
            _ = player(for: sound)
        }
    }

    // MARK: - Внутреннее

    private func player(for sound: BoardSound) -> AVAudioPlayer? {
        if let existing = players[sound] { return existing }

        guard let url = Bundle.module.url(forResource: sound.rawValue, withExtension: "mp3"),
              let player = try? AVAudioPlayer(contentsOf: url) else {
            return nil   // файла нет — просто молчим
        }
        player.prepareToPlay()
        players[sound] = player
        return player
    }

    /// `.ambient` — звуки не глушат чужую музыку и слушаются
    /// переключателя беззвучного режима, как и ожидают от игры.
    private func prepareSessionIfNeeded() {
        guard !sessionReady else { return }
        sessionReady = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
}
