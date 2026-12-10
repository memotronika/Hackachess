//
//  ThemesView.swift
//  HackaChess
//

import SwiftUI
import ChessUI

/// «Настройки → Темы»: четыре вкладки (цвета, фигуры, координаты, стрелки) и закреплённое
/// превью итоговой доски внизу. Выбор применяется сразу и хранится на устройстве.
struct ThemesView: View {
    let store: BoardThemeStore

    @State private var tab: Tab = .colors

    private enum Tab: CaseIterable, Identifiable {
        case colors, pieces, coordinates, arrows

        var id: Self { self }

        var title: String {
            switch self {
            case .colors: AppL10n.themesTabColors.localized
            case .pieces: AppL10n.themesTabPieces.localized
            case .coordinates: AppL10n.themesTabCoordinates.localized
            case .arrows: AppL10n.themesTabArrows.localized
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $tab) {
                ForEach(Tab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)

            ScrollView {
                LazyVStack(spacing: 10) {
                    switch tab {
                    case .colors: colorOptions
                    case .pieces: pieceOptions
                    case .coordinates: coordinateOptions
                    case .arrows: arrowOptions
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                // У вкладок совпадают id опций (blue, purple, green…): без своей
                // идентичности ленивый стек переиспользует строки чужой вкладки
                .id(tab)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { previewBar }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(AppL10n.moreThemes.localized)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Вкладки

    private var colorOptions: some View {
        ForEach(BoardColors.all) { colors in
            let sample = BoardTheme(colors: colors, pieces: store.pieces, coordinates: .none)
            optionRow(
                title: AppL10n.themeName(prefix: "themes.colors.", id: colors.id),
                isSelected: store.colors == colors,
                action: { store.select(colors: colors) }
            ) {
                BoardPreviewView(theme: sample, columns: 4, rows: 2, cellSize: 30,
                                 showsPieces: false, showsCoordinates: false)
            }
        }
    }

    private var pieceOptions: some View {
        ForEach(PieceSet.all) { pieces in
            let sample = BoardTheme(colors: store.colors, pieces: pieces, coordinates: .none)
            optionRow(
                title: AppL10n.themeName(prefix: "themes.pieces.", id: pieces.id),
                isSelected: store.pieces == pieces,
                action: { store.select(pieces: pieces) }
            ) {
                BoardPreviewView(theme: sample, columns: 2, rows: 2, cellSize: 44,
                                 showsPieces: true, showsCoordinates: false)
            }
        }
    }

    private var coordinateOptions: some View {
        ForEach(CoordinateStyle.allCases.reversed(), id: \.self) { style in
            let sample = BoardTheme(colors: store.colors, pieces: store.pieces, coordinates: style)
            optionRow(
                title: AppL10n.themeName(prefix: "themes.coordinates.", id: style.rawValue),
                isSelected: store.coordinates == style,
                action: { store.select(coordinates: style) }
            ) {
                BoardPreviewView(theme: sample, columns: 3, rows: 2, cellSize: 38,
                                 showsPieces: false, showsCoordinates: true)
            }
        }
    }

    private var arrowOptions: some View {
        Group {
            Toggle(isOn: Binding(
                get: { store.arrowOutline },
                set: { store.setArrowOutline($0) }
            )) {
                Text(AppL10n.themesArrowsOutline.localized)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemGroupedBackground))
            )

            ColorPicker(
                AppL10n.themesArrowsColor.localized,
                selection: Binding(
                    get: { store.arrowColor },
                    set: { store.setArrowColor($0) }
                ),
                supportsOpacity: false
            )
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
        }
    }

    // MARK: - Элементы

    private func optionRow<Preview: View>(
        title: String,
        isSelected: Bool,
        action: @escaping () -> Void,
        @ViewBuilder preview: () -> Preview
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                preview()

                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Итоговый вид доски; живёт поверх прокрутки
    private var previewBar: some View {
        BoardPreviewView(theme: store.theme, columns: 4, rows: 3, cellSize: 64,
                         showsArrow: tab == .arrows)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(.regularMaterial)
            .overlay(alignment: .top) { Divider() }
    }
}

#Preview("Themes") {
    NavigationStack {
        ThemesView(store: BoardThemeStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
    }
}
