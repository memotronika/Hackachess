//
//  BotGameView.swift
//  BotsPresentation
//

import SwiftUI
import ChessCore
import ChessUI
import BotsDomain

/// Экран партии с ботом.
struct BotGameView: View {

    let viewModel: BotGameViewModel

    @State private var isResignConfirming = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @ScaledMetric private var resultSheetHeight: CGFloat = 260

    var body: some View {
        Group {
            if case .failed(let failure) = viewModel.state {
                ContentUnavailableView(
                    L10n.gameEngineUnavailable.localized,
                    systemImage: "exclamationmark.triangle",
                    description: Text(Self.message(for: failure))
                )
            } else {
                gameLayout
            }
        }
        .navigationTitle(L10n.name(of: viewModel.bot))
        .boardScreenBackButton()
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.start() }
        .onDisappear { viewModel.stop() }
        .sheet(item: outcomeBinding) { finished in
            BotResultView(outcome: finished.outcome, bot: viewModel.bot) {
                dismiss()
            }
            .presentationDetents([.height(resultSheetHeight)])
            .interactiveDismissDisabled()
        }
        .confirmationDialog(
            L10n.resignConfirm.localized,
            isPresented: $isResignConfirming,
            titleVisibility: .visible
        ) {
            Button(L10n.actionResign.localized, role: .destructive) {
                Task { await viewModel.resign() }
            }
            Button(L10n.actionKeepPlaying.localized, role: .cancel) {}
        }
    }

    private static func message(for failure: BotGameViewModel.Failure) -> String {
        switch failure {
        case .engineDidNotStart: L10n.gameErrorEngineStart.localized
        case .engineGaveNoMove: L10n.gameErrorEngineMove.localized
        }
    }

    private var gameLayout: some View {
        VStack(spacing: 12) {
            header
            BoardView(presenter: viewModel.presenter)
            bottomBlock
        }
        .padding(.vertical, 12)
    }

    // MARK: - Шапка

    private var header: some View {
        HStack(spacing: 12) {
            BotAvatarView(bot: viewModel.bot, size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.name(of: viewModel.bot))
                    .font(.subheadline.weight(.medium))
                Text(L10n.botRating.localized(with: "\(viewModel.bot.elo)"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)

            Spacer()

            // У свободного соперника звёзд нет — показывать нечего
            if !viewModel.bot.isCustom {
                StarsView(earned: viewModel.snapshot.starsIfWon)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Низ

    /// Высота не зависит от состояния, иначе доска прыгает на каждом ходу.
    /// Минимальная, а не точная: с крупным шрифтом блок растёт, но так же
    /// одинаково во всех состояниях.
    private var bottomBlock: some View {
        VStack(spacing: 10) {
            statusLine
            controls
        }
        .frame(minHeight: 96)
    }

    private var statusLine: some View {
        Text(statusText)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .animation(reduceMotion ? nil : .default, value: statusText)
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier("botGame.status")
    }

    private var statusText: String {
        switch viewModel.state {
        case .preparing: L10n.statusPreparing.localized
        case .botThinking: viewModel.isDrawingArrows
            ? L10n.statusDrawingArrows.localized
            : L10n.statusBotThinking.localized(with: L10n.name(of: viewModel.bot))
        case .userTurn: viewModel.isDrawingArrows
            ? L10n.statusDrawingArrows.localized
            : L10n.statusYourMove.localized
        case .finished: L10n.statusFinished.localized
        case .failed: ""
        }
    }

    private var controls: some View {
        HStack(spacing: 8) {
            // Group, а не вложенный стек: иначе четыре кнопки делят ряд неравно.
            // Стрелки не ждут своего хода, поэтому блокируются отдельно
            Group { gameActions }
                .disabled(viewModel.state != .userTurn)
            arrowsButton
        }
        .padding(.horizontal, 16)
    }

    private var arrowsButton: some View {
        controlButton(
            L10n.actionArrows.localized,
            systemImage: "pencil.and.outline",
            hint: L10n.statusDrawingArrows.localized,
            identifier: "botGame.arrows",
            isActive: viewModel.isDrawingArrows
        ) {
            viewModel.toggleArrows()
        }
        .disabled(!viewModel.canDrawArrows)
        .accessibilityAddTraits(viewModel.isDrawingArrows ? .isSelected : [])
    }

    @ViewBuilder
    private var gameActions: some View {
        controlButton(
            L10n.actionHint.localized,
            systemImage: "lightbulb",
            hint: viewModel.bot.isCustom ? nil : L10n.a11yHintHint.localized,
            identifier: "botGame.hint"
        ) {
            Task { await viewModel.takeHint() }
        }

        controlButton(
            L10n.actionTakeBack.localized,
            systemImage: "arrow.uturn.backward",
            hint: viewModel.bot.isCustom ? nil : L10n.a11yHintTakeBack.localized,
            identifier: "botGame.takeBack"
        ) {
            Task { await viewModel.takeBack() }
        }

        controlButton(
            L10n.actionResign.localized,
            systemImage: "flag",
            hint: nil,
            identifier: "botGame.resign"
        ) {
            isResignConfirming = true
        }
    }

    private func controlButton(
        _ title: String,
        systemImage: String,
        hint: String?,
        identifier: String,
        isActive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        let button = Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.body)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }

        return Group {
            if isActive {
                button.buttonStyle(.borderedProminent)
            } else {
                button.buttonStyle(.bordered)
            }
        }
        .accessibilityHint(hint ?? "")
        .accessibilityIdentifier(identifier)
    }

    // MARK: - Итог

    /// Идентификатор выводится из самого исхода, а не создаётся заново:
    /// иначе лист переоткрывался бы на каждой перерисовке.
    private struct FinishedGame: Identifiable {
        let outcome: BotGameOutcome

        var id: String {
            switch outcome {
            case .userWon(let stars): "won-\(stars)"
            case .botWon: "lost"
            case .draw: "draw"
            }
        }
    }

    private var outcomeBinding: Binding<FinishedGame?> {
        Binding(
            get: {
                guard case .finished(let outcome) = viewModel.state else { return nil }
                return FinishedGame(outcome: outcome)
            },
            set: { _ in }
        )
    }
}

// MARK: - Лист результата

struct BotResultView: View {
    let outcome: BotGameOutcome
    let bot: Bot
    /// Вслепую звёзды не начисляются — и не показываются
    var showsStars = true
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 44))
                .foregroundStyle(tint)
                .padding(.top, 28)
                .accessibilityHidden(true)

            Text(title)
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)

            if case .userWon(let stars) = outcome, showsStars, !bot.isCustom {
                StarsView(earned: stars, size: 18)
            }

            Spacer(minLength: 0)

            Button(action: onClose) {
                Text(L10n.resultBackToBots.localized)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
            .accessibilityIdentifier("botGame.result.close")
        }
    }

    private var title: String {
        switch outcome {
        case .userWon: L10n.resultWon.localized
        case .botWon: L10n.resultLost.localized
        case .draw: L10n.resultDraw.localized
        }
    }

    private var icon: String {
        switch outcome {
        case .userWon: "trophy.fill"
        case .botWon: "xmark.circle.fill"
        case .draw: "equal.circle.fill"
        }
    }

    private var tint: Color {
        switch outcome {
        case .userWon: .yellow
        case .botWon: .red
        case .draw: .secondary
        }
    }
}

#if DEBUG
#Preview("Bot game") {
    NavigationStack {
        BotGameView(viewModel: .preview())
    }
}

#Preview("Result") {
    BotResultView(outcome: .userWon(stars: 4), bot: BotCatalogue.all[0]) {}
}
#endif
