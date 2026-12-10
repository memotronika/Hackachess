//
//  EngineActivity.swift
//  Engine
//

import Foundation
import Observation

/// Кто сейчас занимает движок на переднем плане.
///
/// Движок в приложении один. Экраны, где пользователь ждёт ответа
/// движка (анализ позиции, игра с ботом), заявляют о себе здесь, и фоновый
/// анализ партий на это время уступает. `epoch` растёт с каждой заявкой:
/// по нему фоновый анализ узнаёт, что его поиск могли оборвать.
///
/// Заявок два вида. Обычная (`begin`) — экран на переднем плане. Приоритетная
/// фоновая (`beginPriority`) — история партий: она важнее подписок, поэтому
/// подписки уступают и ей. Экран может одолжить движок (`lend`), пока сам
/// ничего не ищет (партия с ботом, пока думает игрок): тогда приоритетная
/// работа идёт, а подписки по-прежнему ждут. `reclaim` забирает движок назад.
///
/// Движок один на процесс, поэтому и учёт его занятости один: `shared`.
/// Потребители получают экземпляр через init (по умолчанию `.shared`),
/// а тесты создают свой.
@MainActor
@Observable
public final class EngineActivity {

    public static let shared = EngineActivity()

    public private(set) var epoch = 0
    private var holders: Set<UUID> = []
    /// Заявки экранов, одолживших движок приоритетной работе
    private var lent: Set<UUID> = []
    /// Приоритетная фоновая работа (история партий)
    private var priorityHolders: Set<UUID> = []

    @ObservationIgnored
    private var listeners: [@MainActor () -> Void] = []

    /// Движок занят — обычный фоновый анализ (подписки) ждёт.
    /// Одолженный экраном движок тоже считается занятым.
    public var isBusy: Bool { !holders.isEmpty || !priorityHolders.isEmpty }

    /// Можно ли приоритетной работе взять движок: ни один экран не держит
    /// его сам (нет заявок или все одолжены)
    public var isFreeForPriorityWork: Bool { holders.isSubset(of: lent) }

    public init() {}

    /// Экран начал пользоваться движком. Вернувшийся токен отдать в `end`.
    public func begin() -> UUID {
        let token = UUID()
        holders.insert(token)
        epoch += 1
        notify()
        return token
    }

    /// Приоритетная фоновая работа взяла движок. Токен — в `end`.
    public func beginPriority() -> UUID {
        let token = UUID()
        priorityHolders.insert(token)
        epoch += 1
        notify()
        return token
    }

    public func end(_ token: UUID?) {
        guard let token else { return }
        lent.remove(token)
        let removed = holders.remove(token) != nil || priorityHolders.remove(token) != nil
        guard removed else { return }
        notify()
    }

    /// Экран сейчас не ищет: движок можно отдать приоритетной работе
    public func lend(_ token: UUID?) {
        guard let token, holders.contains(token), lent.insert(token).inserted else { return }
        notify()
    }

    /// Экрану снова нужен движок. `epoch` растёт: приоритетная работа узнаёт,
    /// что её поиск могли оборвать, и уступает.
    public func reclaim(_ token: UUID?) {
        guard let token, lent.remove(token) != nil else { return }
        epoch += 1
        notify()
    }

    /// Вызывается на каждое начало и конец заявки. Подписчик живёт столько же,
    /// сколько этот объект, поэтому захватывать себя нужно через `[weak self]`.
    public func addListener(_ listener: @escaping @MainActor () -> Void) {
        listeners.append(listener)
    }

    private func notify() {
        for listener in listeners { listener() }
    }
}
