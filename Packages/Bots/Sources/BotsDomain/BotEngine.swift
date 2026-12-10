//
//  BotEngine.swift
//  BotsDomain
//

import Foundation
import ChessCore

/// Что партии с ботом нужно от движка.
///
/// Ходы бота выбирает `ChooseBotMove` через поиск `BotMoveSearch`;
/// движок всегда считает в полную силу.
/// Фича не знает про Arasan, UCI и учёт занятости движка: реализацию
/// (адаптер над `UCIEngine`) пишет приложение.
public protocol BotEngine: BotMoveSearch {

    /// Поднять движок, забрать его у фонового анализа и начать новую партию.
    /// Вызывается при каждом входе в партию.
    func prepare() async throws

    /// Лучший ход в полную силу (подсказка).
    func hint(after moves: [UCIMove], thinkTime: Duration) async -> UCIMove?

    /// Ход за игроком: пока он думает, движок можно отдать анализу истории
    /// партий. Следующие запросы забирают его обратно сами.
    func lend() async

    /// Экран партии закрыт: движок свободен для фоновой работы.
    func release() async
}
