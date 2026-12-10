//
//  BotsScreen.swift
//  HackaChess
//
//  Стыковка режима ботов с приложением.
//


import SwiftUI
import BotsDomain
import BotsPresentation

/// Выход из режима ботов: закрыть полноэкранный режим.
@MainActor
final class BotsRouter: BotsRouting {

    private let onClose: () -> Void

    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    func closeBots() {
        onClose()
    }
}

/// Режим ботов целиком — на доске или вслепую. ViewModel собирается
/// один раз на показ режима.
struct BotsScreen: View {

    @State private var viewModel: BotPickerViewModel

    init(dependencies: AppDependencies, isBlindfold: Bool, onClose: @escaping () -> Void) {
        _viewModel = State(
            initialValue: dependencies.makeBotPickerViewModel(
                router: BotsRouter(onClose: onClose),
                isBlindfold: isBlindfold
            )
        )
    }

    var body: some View {
        BotPickerView(viewModel: viewModel)
    }
}

#Preview {
    BotsScreen(dependencies: AppDependencies(defaults: UserDefaults(suiteName: "preview") ?? .standard),
               isBlindfold: false) {}
}
