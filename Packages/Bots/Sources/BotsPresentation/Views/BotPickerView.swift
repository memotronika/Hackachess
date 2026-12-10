//
//  BotPickerView.swift
//  BotsPresentation
//

import SwiftUI
import BotsDomain

/// Вход в режим ботов: отложенная партия, свободный соперник и уровни.
public struct BotPickerView: View {

    @State private var viewModel: BotPickerViewModel

    /// Высоты листов растут вместе с размером шрифта, иначе крупный
    /// Dynamic Type обрезает кнопку «Играть».
    @ScaledMetric private var cardHeight: CGFloat = 340
    @ScaledMetric private var customCardHeight: CGFloat = 420

    /// ViewModel собирает приложение: фича получает его готовым
    public init(viewModel: BotPickerViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        @Bindable var viewModel = viewModel

        NavigationStack {
            List {
                if let snapshot = viewModel.activeGame, let bot = viewModel.resumableBot {
                    Section {
                        resumeRow(bot: bot, snapshot: snapshot)
                    }
                }

                Section {
                    customRow
                } footer: {
                    Text(L10n.pickerCustomFooter.localized)
                }

                ForEach(viewModel.levels) { level in
                    Section {
                        if viewModel.isUnlocked(level) {
                            ForEach(level.bots) { bot in
                                botRow(bot)
                            }
                        } else {
                            lockedRow(level)
                        }
                    } header: {
                        Text(L10n.pickerLevelHeader.localized(
                            with: "\(level.index + 1)",
                            "\(level.eloRange.lowerBound)–\(level.eloRange.upperBound)"
                        ))
                    }
                }
            }
            .navigationTitle(viewModel.isBlindfold ? L10n.blindfoldTitle.localized : L10n.botsTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L10n.actionClose.localized) { viewModel.close() }
                        .accessibilityIdentifier("bots.close")
                }
            }
            .navigationDestination(isPresented: gameIsPresented) {
                if let game = viewModel.game {
                    if viewModel.isBlindfold {
                        BlindfoldGameView(viewModel: game)
                    } else {
                        BotGameView(viewModel: game)
                    }
                }
            }
            .sheet(isPresented: $viewModel.isCustomCardPresented) {
                CustomBotCardView(
                    elo: $viewModel.customElo,
                    hasActiveGame: viewModel.activeGame != nil
                ) { userIsWhite in
                    viewModel.playCustom(userIsWhite: userIsWhite)
                }
                .presentationDetents([.height(customCardHeight)])
            }
            .sheet(item: $viewModel.cardBot) { bot in
                BotCardView(
                    bot: bot,
                    stars: viewModel.stars(for: bot),
                    hasActiveGame: viewModel.activeGame != nil
                ) { userIsWhite in
                    viewModel.play(bot, userIsWhite: userIsWhite)
                }
                .presentationDetents([.height(cardHeight)])
            }
            .task { await viewModel.reload() }
        }
    }

    /// Возврат с партии (кнопка «назад» или «К списку ботов») обнуляет партию
    private var gameIsPresented: Binding<Bool> {
        Binding(
            get: { viewModel.game != nil },
            set: { isPresented in
                if !isPresented { viewModel.gameClosed() }
            }
        )
    }

    // MARK: - Строки

    private var customRow: some View {
        Button {
            viewModel.isCustomCardPresented = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 20))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.orange.gradient))
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.pickerCustomTitle.localized)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(L10n.pickerCustomSubtitle.localized)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("bots.custom")
    }

    private func botRow(_ bot: Bot) -> some View {
        Button {
            viewModel.cardBot = bot
        } label: {
            HStack(spacing: 12) {
                BotAvatarView(bot: bot)

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.name(of: bot))
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    StarsView(earned: viewModel.stars(for: bot))
                }

                Spacer()

                Text(verbatim: "\(bot.elo)")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(L10n.botRating.localized(with: "\(bot.elo)"))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("bots.bot.\(bot.id)")
    }

    private func lockedRow(_ level: BotLevel) -> some View {
        let unlock = viewModel.unlockProgress(for: level)

        return HStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.system(size: 18))
                .frame(width: 44)
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.pickerLockedTitle.localized)
                    .font(.body.weight(.medium))
                Text(L10n.pickerLockedProgress.localized(with: "\(unlock.done)", "\(unlock.needed)"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("bots.locked.\(level.index)")
    }

    private func resumeRow(bot: Bot, snapshot: BotGameSnapshot) -> some View {
        Button {
            viewModel.resume()
        } label: {
            HStack(spacing: 12) {
                BotAvatarView(bot: bot)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.pickerResumeTitle.localized)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(L10n.pickerResumeSubtitle.localized(
                        with: L10n.name(of: bot),
                        "\(snapshot.moves.count)"
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "play.fill")
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("bots.resume")
    }
}

#if DEBUG
#Preview("Bot picker") {
    BotPickerView(viewModel: .preview())
}
#endif
