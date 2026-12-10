//
//  BoardScreenNavigation.swift
//  ChessUI
//

import SwiftUI

public extension View {
    /// Экран с доской, открытый переходом в `NavigationStack`: своя кнопка «назад»
    /// вместо системной. Вместе с системной кнопкой SwiftUI выключает жест «назад»
    /// от левого края — он перехватывал перетаскивание фигур с крайних вертикалей.
    /// Переход остаётся переходом в стеке (глубокие ссылки и путь не меняются).
    func boardScreenBackButton() -> some View {
        modifier(BoardScreenBackButton())
    }
}

private struct BoardScreenBackButton: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .fontWeight(.semibold)
                    }
                    .accessibilityLabel(Text("action.back", bundle: .module))
                    .accessibilityIdentifier("board.back")
                }
            }
    }
}
