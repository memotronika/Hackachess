//
//  BotGameScreen.swift
//  BotsPresentation
//
//  Партия с ботом отдельным экраном, без выбора соперника: для входов из
//  других режимов (итоги линии дебюта — «Сыграть из этой позиции»).
//

import SwiftUI

public struct BotGameScreen: View {
    private let viewModel: BotGameViewModel

    public init(viewModel: BotGameViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            BotGameView(viewModel: viewModel)
        }
    }
}
