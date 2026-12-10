//
//  UCIEngine.swift
//  Engine
//

import Foundation
import ArasanCore

/// Движок Arasan, живущий внутри нашего процесса.
///
/// Экземпляр ровно один на всё время работы приложения: движок держит
/// состояние в глобальных переменных и второго не допускает. Поднять
/// заново после остановки тоже нельзя — поэтому не останавливаем.
public actor UCIEngine {

    public static let shared = UCIEngine()

    public enum Failure: Error, Equatable {
        case alreadyRunning
        case networkMissing
        case pipeFailed
        case threadFailed
        case unknown(Int32)
    }

    /// Чем ограничиваем поиск.
    ///
    /// Время задаётся всегда, и не только чтобы ход не ждали вечно:
    /// ослабление силы движок применяет лишь когда цель по времени
    /// конечна. С одной лишь глубиной он молча сыграет в полную силу.
    public struct Limits: Sendable {
        public let movetime: Duration
        public let depth: Int?

        public init(movetime: Duration, depth: Int? = nil) {
            self.movetime = movetime
            self.depth = depth
        }
    }

    private struct Waiter {
        let matches: @Sendable (String) -> Bool
        let continuation: CheckedContinuation<String, Never>
    }

    private var isRunning = false

    /// Сколько потоков поиска сейчас задано движку
    private var threadCount = UCIEngine.defaultThreads
    /// Потоки, заказанные во время поиска: применятся после его `bestmove`
    private var pendingThreads: Int?

    /// Потоки по умолчанию: столько получает движок при старте,
    /// и к стольким его возвращает фоновый анализ, уходя.
    public static let defaultThreads = 2
    private var waiters: [Waiter] = []
    private var consumer: Task<Void, Never>?

    /// Идёт ли сейчас поиск: от отправленного `go` до пришедшего `bestmove`.
    /// Новую позицию нельзя отправлять, пока предыдущий поиск не закончился.
    private var isSearching = false

    /// Текущий потоковый анализ, если он запущен
    private var session: AnalysisSession?
    /// Глубина, на которой анализ останавливается сам. Arasan не умеет
    /// ограничивать поиск временем и глубиной сразу (побеждает последнее
    /// слово в `go`), поэтому время задаётся в `go`, а глубину следим мы.
    private var analysisDepthLimit = Int.max
    private var analysisStopSent = false

    /// Номер последнего запроса на анализ. Пока мы ждали остановки
    /// предыдущего поиска, мог прийти ещё один — тогда этот уже не нужен.
    private var requestCounter = 0

    private init() {}

    // MARK: - Жизненный цикл

    /// Поднимает движок и ждёт, пока он отзовётся на рукопожатие UCI.
    public func start(threads: Int = 2, hashSizeMB: Int = 32) async throws {
        guard !isRunning else { return }

        // Имя файла сети меняется с версией, поэтому ищем по расширению
        guard let network = Bundle.module
            .urls(forResourcesWithExtension: "nnue", subdirectory: nil)?
            .first
        else {
            throw Failure.networkMissing
        }

        let code = network.path.withCString {
            arasan_start($0, Int32(threads), Int32(max(4, hashSizeMB)))
        }

        // коды описаны в ArasanCore.h
        switch code {
        case  0: break
        case -1: throw Failure.alreadyRunning
        case -2: throw Failure.networkMissing
        case -3: throw Failure.pipeFailed
        case -4: throw Failure.threadFailed
        default: throw Failure.unknown(code)
        }

        isRunning = true
        threadCount = threads
        startReading()

        send("uci")
        _ = await waitForLine { $0 == "uciok" }
    }

    // MARK: - Команды

    public func send(_ command: String) {
        command.withCString { arasan_send($0) }
    }

    /// Сила по внутренней шкале движка: 0 — минимум, 100 — полная.
    ///
    /// Единственный путь к уровням ниже тысячи по Elo: шкала Elo — это
    /// переименование этой же, и 1000 там означает ровно ноль здесь.
    /// Какому рейтингу какой уровень соответствует — вопрос измерения.
    public func setStrength(level: Int) {
        arasan_set_strength(Int32(min(max(level, 0), 100)))
    }

    /// То же через рейтинг, для уровней от тысячи и выше.
    public func setStrength(elo: Int) {
        let clamped = min(max(elo, 1000), 3450)
        send("setoption name UCI_LimitStrength value true")
        send("setoption name UCI_Elo value \(clamped)")
    }

    /// Число потоков поиска.
    ///
    /// Если поиск идёт, команда откладывается до его конца: смена потоков
    /// посреди поиска навсегда лишает Arasan ответа `bestmove` (проверено
    /// на движке), и все, кто его ждёт, зависают. Так было, когда фоновый
    /// анализ истории менял потоки во время хода бота.
    public func setThreads(_ count: Int) {
        let clamped = min(max(count, 1), 8)
        if isSearching {
            pendingThreads = clamped == threadCount ? nil : clamped
            return
        }
        pendingThreads = nil
        guard clamped != threadCount else { return }
        threadCount = clamped
        send("setoption name Threads value \(clamped)")
    }

    /// Отложенная смена потоков — выполняется, как только поиск закончится
    private func applyPendingThreads() {
        guard !isSearching, let pending = pendingThreads else { return }
        pendingThreads = nil
        guard pending != threadCount else { return }
        threadCount = pending
        send("setoption name Threads value \(pending)")
    }

    /// Полный анализ одной позиции: ждёт, пока поиск упрётся в лимит,
    /// и отдаёт последний снимок. nil — поиск оборвали раньше первой
    /// полной итерации (например, его перебил другой экран).
    public func evaluate(fen: String, multiPV: Int = 1, limits: AnalysisLimits) async -> AnalysisUpdate? {
        let stream = await startAnalysis(fen: fen, multiPV: multiPV, limits: limits)
        var last: AnalysisUpdate?
        for await update in stream {
            last = update
        }
        return last
    }

    /// Анализ ровно до глубины `depth` средствами самого движка (`go depth`),
    /// без лимита времени и без нашей команды `stop`.
    ///
    /// Для коротких поисков, которые идут один за другим (ходы ботов).
    /// `stop` посреди поиска иногда оставляет в хеш-таблице Arasan неверную
    /// оценку мата — в отладочной сборке это падение в `hash.h`
    /// (`scoreToHashValue`), в релизной — испорченные оценки. Здесь поиск
    /// всегда доходит до конца сам. nil — поиск перебил другой запрос.
    public func evaluate(fen: String, multiPV: Int = 1, depth: Int) async -> AnalysisUpdate? {
        let stream = await startSearch(
            fen: fen,
            multiPV: multiPV,
            go: "go depth \(max(1, depth))",
            depthLimit: Int.max
        )
        var last: AnalysisUpdate?
        for await update in stream {
            last = update
        }
        return last
    }

    public func setFullStrength() {
        send("setoption name UCI_LimitStrength value false")
    }

    public func newGame() async {
        send("ucinewgame")
        await waitUntilReady()
    }

    public func waitUntilReady() async {
        send("isready")
        _ = await waitForLine { $0 == "readyok" }
    }

    /// Прерывает поиск. Ответ bestmove всё равно придёт.
    public func stopSearching() {
        send("stop")
    }

    // MARK: - Поиск

    /// Лучший ход для позиции. `fen` == nil означает начальную расстановку.
    /// Возвращает ход в нотации UCI, например "e2e4" или "e7e8q".
    public func bestMove(
        fen: String? = nil,
        moves: [String] = [],
        limits: Limits
    ) async -> String? {
        await haltSearch()

        var position = fen.map { "position fen \($0)" } ?? "position startpos"
        if !moves.isEmpty {
            position += " moves " + moves.joined(separator: " ")
        }
        send(position)

        var go = "go movetime \(limits.movetime.milliseconds)"
        if let depth = limits.depth {
            go += " depth \(depth)"
        }
        isSearching = true
        send(go)

        let answer = await waitForLine { $0.hasPrefix("bestmove") }

        // "bestmove e2e4 ponder e7e5"
        let parts = answer.split(separator: " ")
        guard parts.count >= 2 else { return nil }
        let move = String(parts[1])
        return move == "(none)" ? nil : move
    }

    // MARK: - Анализ позиции

    /// Готовит движок к анализу: полная сила и чистый вид после партии с ботом.
    /// Вызывать при входе в анализ, не перед каждой позицией.
    public func configureForAnalysis() async {
        await haltSearch()
        setFullStrength()
        setStrength(level: 100)
        await newGame()
    }

    /// Запускает поиск и отдаёт поток снимков: на каждой итерации
    /// углубления — лучшая линия и, при `multiPV` > 1, следующие за ней.
    ///
    /// Поток заканчивается сам, когда поиск упирается в лимит. Отмена
    /// потребителя останавливает поиск. Предыдущий анализ прерывается:
    /// движок один, и два поиска сразу он не ведёт.
    ///
    /// Оценки приходят с точки зрения стороны, чей ход в `fen`.
    public func startAnalysis(
        fen: String,
        multiPV: Int = 1,
        limits: AnalysisLimits = .standard
    ) async -> AsyncStream<AnalysisUpdate> {
        await startSearch(
            fen: fen,
            multiPV: multiPV,
            go: "go movetime \(limits.movetime.milliseconds)",
            depthLimit: limits.depth
        )
    }

    /// Общий запуск анализа. `depthLimit` — глубина, на которой мы сами
    /// пошлём `stop`; `Int.max` — не посылать, поиск кончится по `go`.
    private func startSearch(
        fen: String,
        multiPV: Int,
        go: String,
        depthLimit: Int
    ) async -> AsyncStream<AnalysisUpdate> {
        requestCounter += 1
        let request = requestCounter

        await haltSearch()

        // пока ждали остановки, пришёл более новый запрос
        guard request == requestCounter, isRunning else {
            return AsyncStream { $0.finish() }
        }

        // Снимки полные, так что устаревший можно выбросить, не потеряв ничего
        let (stream, continuation) = AsyncStream<AnalysisUpdate>.makeStream(
            bufferingPolicy: .bufferingNewest(1)
        )

        continuation.onTermination = { [weak self] reason in
            guard case .cancelled = reason else { return }
            Task { await self?.cancelAnalysis(request: request) }
        }

        session = AnalysisSession(multiPV: max(1, multiPV), continuation: continuation)

        send("setoption name MultiPV value \(max(1, multiPV))")
        send("position fen \(fen)")
        isSearching = true
        analysisDepthLimit = depthLimit
        analysisStopSent = false
        send(go)

        return stream
    }

    /// Прерывает анализ и ждёт, пока движок освободится.
    /// Вызывать при выходе с экрана анализа.
    public func stopAnalysis() async {
        requestCounter += 1
        await haltSearch()
    }

    private func cancelAnalysis(request: Int) {
        // Если с тех пор запущен новый анализ, старый уже остановлен им
        guard request == requestCounter, isSearching else { return }
        send("stop")
    }

    /// Останавливает идущий поиск и дожидается его `bestmove`.
    ///
    /// Цикл, а не одна проверка: актор реентерабелен. Пока мы ждали
    /// `bestmove`, его могли ждать и другие вызовы; первый из проснувшихся
    /// уже запустил свой поиск. Без повторной проверки мы отправили бы
    /// `go` поверх идущего поиска, а Arasan на два `go` подряд отвечает
    /// одним `bestmove` — второй ждущий не дождался бы никогда, и движок
    /// навсегда остался бы «занят» (бот зависал на «Подготовке движка»).
    private func haltSearch() async {
        while isSearching {
            send("stop")
            _ = await waitForLine { $0.hasPrefix("bestmove") }
        }
    }

    /// Накопитель линий одного анализа. Живёт только внутри актора.
    private final class AnalysisSession {
        private let multiPV: Int
        private let continuation: AsyncStream<AnalysisUpdate>.Continuation
        private var lines: [AnalysisLine] = []

        init(multiPV: Int, continuation: AsyncStream<AnalysisUpdate>.Continuation) {
            self.multiPV = multiPV
            self.continuation = continuation
        }

        func apply(_ line: AnalysisLine) {
            guard line.rank <= multiPV else { return }

            // Линии одной итерации идут подряд, начиная с первой
            if line.rank == 1 { lines.removeAll(keepingCapacity: true) }
            lines.removeAll { $0.rank == line.rank }
            lines.append(line)
            lines.sort { $0.rank < $1.rank }

            let depth = lines.first?.depth ?? line.depth
            continuation.yield(AnalysisUpdate(depth: depth, lines: lines))
        }

        func finish() {
            continuation.finish()
        }
    }

    // MARK: - Чтение ответов

    private func startReading() {
        let (stream, continuation) = AsyncStream<String>.makeStream(
            bufferingPolicy: .unbounded
        )

        // Отдельный поток, потому что arasan_read_line блокируется,
        // а занимать блокировкой поток исполнителя задач нельзя.
        let thread = Thread {
            let capacity = 4096
            var buffer = [CChar](repeating: 0, count: capacity)

            while true {
                let length = arasan_read_line(&buffer, Int32(capacity))
                if length < 0 { break }
                continuation.yield(String(cString: buffer))
            }
            continuation.finish()
        }
        thread.name = "arasan-uci-reader"
        thread.start()

        // Поток отдаёт строки в порядке поступления, и разбираем мы их
        // тоже по очереди — иначе info и bestmove могут перемешаться.
        consumer = Task { [weak self] in
            for await line in stream {
                await self?.receive(line)
            }
        }
    }

    private func receive(_ line: String) {
        if line.hasPrefix("bestmove") {
            isSearching = false
            // до того, как проснутся ждущие: их следующий `go` уже с новыми потоками
            applyPendingThreads()
            session?.finish()
            session = nil
        } else if let session, line.hasPrefix("info "),
                  let parsed = UCIInfoParser.parse(line) {
            session.apply(parsed)

            if parsed.depth >= analysisDepthLimit, !analysisStopSent {
                analysisStopSent = true
                send("stop")
            }
        }

        // Сюда попадает всё, что процесс пишет в stdout, включая print()
        // из Swift. Посторонние строки просто ни с чем не совпадут.
        var remaining: [Waiter] = []
        remaining.reserveCapacity(waiters.count)

        for waiter in waiters {
            if waiter.matches(line) {
                waiter.continuation.resume(returning: line)
            } else {
                remaining.append(waiter)
            }
        }
        waiters = remaining
    }

    private func waitForLine(
        matching predicate: @escaping @Sendable (String) -> Bool
    ) async -> String {
        await withCheckedContinuation { continuation in
            waiters.append(Waiter(matches: predicate, continuation: continuation))
        }
    }
}

private extension Duration {
    var milliseconds: Int {
        let (seconds, attoseconds) = components
        return Int(seconds) * 1000 + Int(attoseconds / 1_000_000_000_000_000)
    }
}
