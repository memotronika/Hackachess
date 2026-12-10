//
//  BotAvatarView.swift
//  BotsPresentation
//

import SwiftUI
import BotsDomain

/// Заглушка аватара: монограмма на цветном круге, цвет — по уровню.
/// Когда появятся картинки, меняется только это представление.
/// Для VoiceOver скрыта: имя бота читает строка, в которой стоит аватар.
struct BotAvatarView: View {
    let bot: Bot
    var size: CGFloat = 44

    private static let palette: [Color] = [
        .mint, .teal, .blue, .indigo, .purple, .pink
    ]

    /// У свободного соперника свой цвет: его levelIndex равен −1, а остаток
    /// от деления в Swift сохраняет знак, так что в палитру с ним не войти.
    private var tint: Color {
        guard !bot.isCustom else { return .orange }
        let index = abs(bot.levelIndex) % Self.palette.count
        return Self.palette[index]
    }

    /// Буквы из локализованного имени: «Рита Соболь» → «РС», «Rita Sobol» → «RS»
    private var monogram: String {
        let words = L10n.name(of: bot).split(separator: " ")
        return String(words.prefix(2).compactMap(\.first)).uppercased()
    }

    var body: some View {
        Circle()
            .fill(tint.gradient)
            .frame(width: size, height: size)
            .overlay {
                Text(verbatim: monogram)
                    .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .accessibilityHidden(true)
    }
}

/// Пять звёзд, из них заполнено сколько заработано.
/// Для VoiceOver — одна фраза «3 из 5 звёзд».
struct StarsView: View {
    let earned: Int
    var size: CGFloat = 11

    @ScaledMetric(relativeTo: .caption) private var scale: CGFloat = 1

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { index in
                Image(systemName: index <= earned ? "star.fill" : "star")
                    .font(.system(size: size * scale))
                    .foregroundStyle(index <= earned ? Color.yellow : Color.secondary.opacity(0.35))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.a11yStars.localized(with: "\(earned)"))
    }
}

/// Выбор стороны перед партией. Общий для карточки бота и свободного соперника.
struct SidePickerView: View {

    enum Side: String, CaseIterable, Identifiable {
        case white, black, random
        var id: String { rawValue }

        var title: String {
            switch self {
            case .white: L10n.sideWhite.localized
            case .black: L10n.sideBlack.localized
            case .random: L10n.sideRandom.localized
            }
        }

        /// Случайная сторона разыгрывается в момент старта, а не при выборе
        var resolvedIsWhite: Bool {
            switch self {
            case .white: true
            case .black: false
            case .random: Bool.random()
            }
        }
    }

    @Binding var side: Side

    var body: some View {
        Picker(L10n.sideTitle.localized, selection: $side) {
            ForEach(Side.allCases) { option in
                Text(option.title).tag(option)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("bots.side")
    }
}

/// Главная кнопка карточек: «Играть»
struct PlayButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(L10n.actionPlay.localized)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("bots.play")
    }
}

#if DEBUG
#Preview("Avatar and stars") {
    VStack(spacing: 16) {
        BotAvatarView(bot: BotCatalogue.all[10], size: 72)
        StarsView(earned: 3, size: 18)
        SidePickerView(side: .constant(.white))
        PlayButton {}
    }
    .padding()
}
#endif
