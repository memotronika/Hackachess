//
//  HackaChessApp.swift
//  HackaChess
//


import SwiftUI
import ChessUI

@main
struct HackaChessApp: App {
    @State private var dependencies: AppDependencies

    init() {
        BoardSoundPlayer.shared.preload()
        BoardHapticPlayer.shared.preload()
        _dependencies = State(initialValue: AppDependencies())
    }

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
        }
    }
}
