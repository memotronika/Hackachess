//
//  TwoPlayersView.swift
//  HackaChess
//

import SwiftUI
import ChessCore
import ChessUI

/// Экран игры вдвоём: телефон лежит между игроками. Белые снизу, чёрные
/// фигуры и верхняя строка статуса развёрнуты к сопернику.
struct TwoPlayersView: View {
    @State private var viewModel: TwoPlayersViewModel
    @State private var isNewGameConfirming = false
    private let onClose: () -> Void

    init(defaults: UserDefaults, onClose: @escaping () -> Void) {
        _viewModel = State(initialValue: TwoPlayersViewModel(defaults: defaults))
        self.onClose = onClose
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                statusLine
                    .rotationEffect(.degrees(180))
                    .accessibilityHidden(true)

                BoardView(presenter: viewModel.presenter)

                statusLine
                    .accessibilityIdentifier("twoPlayers.status")

                controls
            }
            .frame(maxHeight: .infinity)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(AppL10n.actionClose.localized, action: onClose)
                        .accessibilityIdentifier("twoPlayers.close")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                AppL10n.twoNewGameConfirm.localized,
                isPresented: $isNewGameConfirming,
                titleVisibility: .visible
            ) {
                Button(AppL10n.twoNewGame.localized, role: .destructive) { viewModel.newGame() }
                Button(AppL10n.twoKeepPlaying.localized, role: .cancel) {}
            }
        }
    }

    private var statusLine: some View {
        Text(statusText)
            .font(.headline)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
    }

    private var statusText: String {
        let text: AppL10n = switch viewModel.status {
        case .turn(.white, false): .twoTurnWhite
        case .turn(.black, false): .twoTurnBlack
        case .turn(.white, true): .twoCheckWhite
        case .turn(.black, true): .twoCheckBlack
        case .checkmate(.white): .twoWinWhite
        case .checkmate(.black): .twoWinBlack
        case .draw: .twoDraw
        }
        return text.localized
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                viewModel.takeBack()
            } label: {
                Label(AppL10n.twoTakeBack.localized, systemImage: "arrow.uturn.backward")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .disabled(!viewModel.canTakeBack)
            .accessibilityIdentifier("twoPlayers.takeBack")

            Button {
                // законченную партию стирать не жалко — спрашивать незачем
                if viewModel.canInteract {
                    isNewGameConfirming = true
                } else {
                    viewModel.newGame()
                }
            } label: {
                Label(AppL10n.twoNewGame.localized, systemImage: "plus")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .disabled(!viewModel.canTakeBack)
            .accessibilityIdentifier("twoPlayers.newGame")
        }
        .buttonStyle(.bordered)
        .padding(.horizontal, 16)
    }
}

#Preview("Two players") {
    TwoPlayersView(defaults: UserDefaults(suiteName: "preview") ?? .standard) {}
}
