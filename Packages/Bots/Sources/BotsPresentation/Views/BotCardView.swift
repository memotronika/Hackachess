//
//  BotCardView.swift
//  BotsPresentation
//

import SwiftUI
import BotsDomain

/// Карточка бота перед партией: имя, рейтинг, звёзды, выбор стороны.
struct BotCardView: View {
    let bot: Bot
    let stars: Int
    let hasActiveGame: Bool
    let onStart: (_ userIsWhite: Bool) -> Void

    @State private var side: SidePickerView.Side = .white

    var body: some View {
        VStack(spacing: 16) {
            BotAvatarView(bot: bot, size: 72)
                .padding(.top, 24)

            VStack(spacing: 4) {
                Text(L10n.name(of: bot))
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(L10n.botRating.localized(with: "\(bot.elo)"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            StarsView(earned: stars, size: 15)

            SidePickerView(side: $side)
                .padding(.horizontal, 20)

            PlayButton { onStart(side.resolvedIsWhite) }
                .padding(.horizontal, 20)

            if hasActiveGame {
                Text(L10n.cardReplaceWarning.localized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Spacer(minLength: 0)
        }
    }
}

/// Карточка свободного соперника: рейтинг ползунком, выбор стороны.
struct CustomBotCardView: View {
    @Binding var elo: Int
    let hasActiveGame: Bool
    let onStart: (_ userIsWhite: Bool) -> Void

    @State private var side: SidePickerView.Side = .white
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Шаг в 25 пунктов: мельче — иллюзия точности, которой у нас нет.
    private static let step = 25

    /// Ползунок ходит по рейтингу, а движку нужна его собственная шкала.
    private var sliderValue: Binding<Double> {
        Binding(
            get: { Double(elo) },
            set: { elo = BotStrengthScale.clampElo(Int($0.rounded())) }
        )
    }

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 2) {
                Text(verbatim: "\(elo)")
                    .font(.system(.largeTitle, design: .rounded).weight(.semibold))
                    .contentTransition(reduceMotion ? .identity : .numericText())
                Text(L10n.customApproximate.localized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 26)
            // число уже читает ползунок
            .accessibilityHidden(true)

            VStack(spacing: 6) {
                Slider(
                    value: sliderValue,
                    in: Double(BotStrengthScale.minimumElo)...Double(BotStrengthScale.maximumElo),
                    step: Double(Self.step)
                )
                .accessibilityLabel(L10n.a11ySlider.localized)
                .accessibilityValue(Text(verbatim: "\(elo)"))
                .accessibilityHint(L10n.customUncalibrated.localized)
                .accessibilityIdentifier("bots.custom.slider")

                HStack {
                    Text(verbatim: "\(BotStrengthScale.minimumElo)")
                    Spacer()
                    Text(verbatim: "\(BotStrengthScale.maximumElo)")
                }
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            }
            .padding(.horizontal, 24)

            SidePickerView(side: $side)
                .padding(.horizontal, 24)

            PlayButton { onStart(side.resolvedIsWhite) }
                .padding(.horizontal, 24)

            VStack(spacing: 4) {
                Text(L10n.customUncalibrated.localized)
                if hasActiveGame {
                    Text(L10n.cardReplaceWarning.localized)
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 28)

            Spacer(minLength: 0)
        }
    }
}

#if DEBUG
#Preview("Bot card") {
    BotCardView(bot: BotCatalogue.all[12], stars: 3, hasActiveGame: true) { _ in }
}

#Preview("Custom card") {
    CustomBotCardView(elo: .constant(1200), hasActiveGame: false) { _ in }
}
#endif
