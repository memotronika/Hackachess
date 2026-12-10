# Bots

Режим «против ботов»: 30 соперников на шести уровнях (200–2000), звёзды за
победу, открытие уровней по чистым победам, свободный соперник с ползунком
силы, подсказка и возврат хода, отложенная партия.

Тот же режим работает **вслепую** (`isBlindfold`): доски нет, ход набирается
записью SAN, доску можно подсмотреть, удерживая кнопку. Соперник только
свободный (силу задаёт игрок), звёзд нет, отложенная партия своя.

Премиума нет: уровни открываются только победами. История партий в HackaChess не подключена (`NoBotGameRecorder`).

## Слои

Один пакет, три цели. Границы держит компилятор.

| Цель | Что внутри | Что видит |
|---|---|---|
| `BotsDomain` | `Bot`, `BotLevel`, `BotStyle`, `BotCatalogue`, `BotStrengthScale`, `ChooseBotMove`, `BotRandomSource`, `BlindfoldNotation` (разбор набранного хода), `BlindfoldBotStore`, `BotProgress`, `BotGameSnapshot`, `BotGameOutcome`, `FinishBotGame`, протоколы `BotProgressStore`, `BotMoveSearch`, `BotEngine`, `BotGameRecorder` (запись в историю партий), `BotsRouting` | только `ChessCore` |
| `BotsData` | `UserDefaultsBotProgressStore`, `ArasanBotEngine` | `BotsDomain`, `ChessCore`, `Engine` |
| `BotsPresentation` | `BotPickerViewModel`, `BotGameViewModel`, экраны (`BotGameView` на доске, `BlindfoldGameView` вслепую), `L10n` + `Localizable.xcstrings` | `BotsDomain`, `ChessCore`, `ChessUI` |

## Точки входа

| Тип | Роль |
|---|---|
| `BotPickerView(viewModel:)` | Весь режим: список, карточки, партия внутри своего `NavigationStack` |
| `BotPickerViewModel(store:engine:recorder:isBlindfold:router:)` | Состояние списка и вход в партию. Создаёт `BotGameViewModel` сам. `isBlindfold` выбирает экран партии |

## Зависимости (всё через init)

| Что | Протокол (`BotsDomain`) | Реализация |
|---|---|---|
| Звёзды и отложенная партия | `BotProgressStore` | `UserDefaultsBotProgressStore` (`BotsData`) |
| Движок | `BotEngine` | `ArasanBotEngine` (`BotsData`) |
| История партий (не используется) | `BotGameRecorder` | `NoBotGameRecorder` (значение по умолчанию) |
| Выход из режима | `BotsRouting` | `BotsRouter` (приложение, `HackaChess/Bots/BotsScreen.swift`) |

`BotsDomain` и `BotsPresentation` не знают про Arasan, UCI-строки и `EngineActivity`: это скрыто в адаптере `BotsData`.

## Полный путь данных

### 1. Сборка
1. `AppDependencies()` создаёт `UserDefaultsBotProgressStore()` (`botProgress`) и хранит `ArasanBotEngine(activity: .shared)` (`botEngine`; движок не запускается).
2. Пользователь выбирает «Против ботов» → `RootView` → `fullScreenCover(item: $activeMode)` → `BotsScreen(dependencies:onClose:)`.
3. `BotsScreen` создаёт `BotsRouter(onClose:)` и `dependencies.makeBotPickerViewModel(router:)` → `BotPickerViewModel(store:engine:router:)`, хранит его в `@State`.
4. `BotPickerView(viewModel:)` хранит ViewModel в `@State`.

### 2. Список
1. `.task` → `viewModel.reload()` → `store.progress()` (звёзды) и `store.activeGame()` (отложенная партия).
2. Уровни — `BotCatalogue.levels`. Уровень открыт, если `BotProgress.isUnlocked(levelIndex:)`: первый — всегда, каждый следующий — когда на предыдущем `cleanWins ≥ cleanWinsToUnlock` (`bots.count / 2 + 1`). Открытые уровни не хранятся — выводятся из звёзд.
3. Отложенная партия → `resumableBot` = `BotCatalogue.bot(for: snapshot)` (свободный собирается из `customElo`).
4. Имена ботов: `L10n.name(of:)` → ключ `bot.name.<nameID>` в каталоге строк.

### 3. Вход в партию
1. Строка бота → `cardBot = bot` → лист `BotCardView` (звёзды, сторона) → `play(bot, userIsWhite:)`.
   Свободный соперник → `isCustomCardPresented` → `CustomBotCardView` (ползунок `customElo`, шаг 25) → `playCustom(userIsWhite:)` → `play(.custom(elo:), …)`.
   Строка «Продолжить партию» → `resume()` → `play(bot, userIsWhite: snapshot.userIsWhite)`.
2. `play` закрывает листы; если тот же бот, та же сторона и тот же `customElo`, берёт отложенный снимок, иначе `BotGameSnapshot.new(bot:userIsWhite:)`. Создаёт `BotGameViewModel(bot:snapshot:engine:store:)` и кладёт в `game`.
3. `game != nil` → `navigationDestination(isPresented:)` → `BotGameView(viewModel:)`.

### 4. Партия
1. `.task` → `start()`: `session += 1`, `restorePosition()` (ходы снимка молча → `presenter.resetBoard`), `engine.prepare()`.
   Адаптер: `EngineActivity.begin()` (фоновый анализ уступает), `UCIEngine.start()`, `stopAnalysis()`, `newGame()`, одна линия, стандартные потоки, полная сила.
2. Экран успел закрыться → `engine.release()` и выход. Иначе `store.setActiveGame(snapshot)` (прежняя отложенная партия стирается) → `advance`.
3. `advance(session:)`: `BotGameOutcome.evaluate` (мат/ничья) → `finish`; ход пользователя → `.userTurn`; ход бота → `playBotMove`.
4. `playBotMove`: `chooseMove(after: snapshot.uciMoves, style: bot.style)` (см. «Как бот выбирает ход») → пауза до `bot.thinkTime` с начала хода → `game.makeMove` → `presenter.didApplyMove` → `snapshot.moves.append` → `store.setActiveGame` → `advance`.
5. Касание доски → `BoardPresenter` → `handleMoveIntent(from:to:promotion:)` → `game.makeMove` → `presenter.didApplyMove` → `snapshot.moves.append` → `.botThinking` → `advance`.
6. Ответы движка сверяются с `session`: если экран ушёл, доска не трогается.

### 5. Подсказка, возврат хода, сдача
- `takeHint()`: `hintsUsed += 1`, сохранить, `engine.hint(after:thinkTime: 600 мс)` (адаптер: одна линия, поиск в полную силу) → `presenter.addArrow`.
- `takeBack()`: `takebacksUsed += 1`, снять 2 полухода, `game.undo()` ×2, `presenter.resetBoard`, сохранить.
- Каждая подсказка и возврат стоят звезды: `starsIfWon = max(1, 5 − hints − takebacks)`.

### Стрелки (только партия на доске)
- Кнопка «Стрелки» в `BotGameView` → `toggleArrows()` → `presenter.toggleDrawMode()`. Доступна, пока `canDrawArrows` (`.userTurn` или `.botThinking`), остальные кнопки — только в свой ход.
- В режиме рисования (`isDrawingArrows`) жест `BoardView` идёт в `drawBegan` / `drawChanged` / `drawEnded`, ходы не делаются; строка статуса объясняет, что делать. Та же стрелка повторно — стирает, касание клетки — подсвечивает.
- Нарисованное остаётся после выключения режима и после хода бота. `presenter.clearAnnotations()` вызывается на ходу игрока (`handleMoveIntent`) и в `takeBack()` — вместе со стрелкой подсказки. `finish` выключает режим.
- Стрелки не сохраняются в `BotGameSnapshot` и звёзд не стоят.
- `resign()` → `finish(.botWon)`.

### 6. Итог
1. `finish(outcome)` → `.finished(outcome)` → `FinishBotGame`: победа над обычным ботом → `store.record(botID:stars:)` (только если больше прежнего); всегда `store.setActiveGame(nil)`.
1. `recorder.gameChanged` / `gameFinished` / `gameAbandoned` вызываются, но в HackaChess это `NoBotGameRecorder`, который ничего не пишет.
1. Пока ход за игроком, `engine.lend()` отдаёт движок (в HackaChess фонового анализа нет); `candidates`, `score`, `bestMove` и `hint` забирают его сами и заново ставят одну линию, стандартные потоки и полную силу.
2. `.finished` → лист `BotResultView` → «К списку ботов» → `dismiss()`.
3. Возврат со стека → `gameIsPresented = false` → `gameClosed()` → `game = nil`, `reload()`.
4. `onDisappear` → `stop()`: `session += 1`, `engine.release()` → `EngineActivity.end`.

### 7. Выход
«Закрыть» → `viewModel.close()` → `router.closeBots()` → `BotsRouter.onClose` → `RootView.activeMode = nil`.

### 8. Вслепую
1. «Играть» → «Вслепую» → `RootView` (`activeMode = .blindfold`) → `BotsScreen(dependencies:isBlindfold: true)` → `makeBotPickerViewModel(router:isBlindfold: true)`.
2. Хранилище — `BlindfoldBotStore(base: botProgress, games: blindfoldBotGames)`: `progress()` читается из обычного прогресса (те же открытые уровни), `record` ничего не делает (звёзд нет), отложенная партия — в `UserDefaultsBotProgressStore(activeGameKey: "bots.blindfold.activeGame")`, поэтому партия на доске не стирается.
3. Список — тот же `BotPickerView` с заголовком «Вслепую», но `levels` пуст: только «Продолжить партию» и свободный соперник. `game != nil` → `BlindfoldGameView(viewModel:)` вместо `BotGameView`.
4. Ход: строка набранного (только показ, системной клавиатуры нет), кнопка удаления последнего символа и панель в четыре ряда — фигуры `K Q R B N`, вертикали `a–h`, горизонтали `1–8` и значки `x = + # O-O O-O-O`. Кнопка панели недоступна, если `BlindfoldNotation.isPossiblePrefix(input + символ)` ложно: такая запись не станет ходом ни в какой позиции (порядок частей, превращение только на 1/8 горизонтали, взятие пешкой только на соседнюю вертикаль). Отправка → `BotGameViewModel.play(notation:)` → `BlindfoldNotation.move(from:in: game)` → при успехе `handleMoveIntent(from:to:promotion:)` (дальше всё как на доске), при ошибке — `BlindfoldMoveError` под полем, текст остаётся для правки.
5. Разбор нестрогий: `x + # ! ? = -` и пробелы необязательны, рокировка буквой O или нулём, принимается длинная запись (`e2e4`). Строчная `b` в начале — вертикаль пешки, прописная — слон. Пешка без вертикали только продвигается. Ход короля на две клетки рокировкой не считается.
6. Ошибки: `unrecognized` (не запись хода), `illegal`, `ambiguous` (нужна вертикаль или горизонталь), `promotionPieceRequired`; `empty` молча игнорируется.
7. «Подсмотреть»: пока кнопка удерживается, вместо записи по центру показывается `BoardView` (без касаний). VoiceOver переключает показ действием.
8. Возврат хода и сдача — в меню тулбара. Подсказки вслепую нет. Итог — `BotResultView(showsStars: false)`.

## Как бот выбирает ход

Движок всегда считает в полную силу. Слабость — в том, как бот пользуется его ответами (`ChooseBotMove`, параметры — `BotStyle` в `BotCatalogue`):

1. Единственный допустимый ход → играется сразу.
2. С вероятностью `randomMoveChance` → случайный допустимый ход (`ChooseBotMove.legalMoves`, превращение — в ферзя). Есть только у слабых ботов.
3. `engine.candidates(after:depth: sightDepth, count: 8)` → лучшие ходы на глубине бота: то, что он «видит». Ходы, которых нет среди допустимых, отбрасываются.
   Адаптер: позиция → FEN, `UCIEngine.startAnalysis(multiPV: 8, depth)`, берётся самый полный снимок; мат → `±(BotScore.mate − N)`.
4. С вероятностью `trapChance` → поиск ловушки: каждый увиденный ход проверяется `engine.score(after: moves + [ход], depth: sightDepth + 4)` (оценка глазами соперника, поэтому со знаком минус). Ловушка — ход не хуже лучшего увиденного на `choiceMargin + 60`, который при проверке проигрывает лучшему хотя бы `ChooseBotMove.trapLoss` (150). Нашлась → бот её играет.
5. Иначе — любой ход, который на глубине бота хуже лучшего не больше чем на `choiceMargin`.

Партия не встаёт из-за движка: если на шаге 3 линий нет (адаптер пишет в журнал `Bots` позицию FEN), ход берётся `engine.bestMove` (обычный поиск в полную силу, 500 мс), без него — случайный допустимый. `nil` бывает только без допустимых ходов, а такую позицию `advance` уже закончил как мат или пат.

Случайность — через `BotRandomSource` (`SystemBotRandomSource`; в тестах — сценарий). Свободный бот берёт стиль из `BotStrengthScale.style(forElo:)`: у ботов каталога — их собственный, между ними — по прямой, за краями — опоры «почти случайно» (100) и «полная сила» (3400).

Числа стиля — первая прикидка. Подбирать партиями против ботов известной силы.

## Ошибки

| Ситуация | Что видит пользователь |
|---|---|
| Движок не запустился | «Движок недоступен» + совет закрыть и повторить |
| Движок не вернул допустимый ход в нетерминальной позиции | То же, позиция сохранена (раньше здесь был бесконечный цикл запросов) |
| Испорчен прогресс в UserDefaults | Прогресс с нуля, ошибка в журнале `Bots` |
| Испорчена отложенная партия | Она удаляется, ошибка в журнале |
| Не удалось сохранить | Ошибка в журнале, партия продолжается |
| Вслепую: ход не разобран, невозможен, неоднозначен или без фигуры превращения | Красная подсказка под полем ввода, набранный текст остаётся |

## Локализация и доступность

- Строки: `Sources/BotsPresentation/Resources/Localizable.xcstrings`, языки en (исходный), ru, uk, pt-BR, es-419. Доступ — enum `L10n`.
- Имена ботов: кириллица для ru/uk, латиница для остальных. Новый бот = новая строка в `BotCatalogue` + ключ `bot.name.<id>` в каталоге.
- VoiceOver: звёзды читаются фразой «3 из 5 звёзд», аватары и декоративные иконки скрыты, строки списка — один элемент, у подсказки и возврата хода есть пояснение о цене. Reduce Motion отключает анимацию статуса и смены числа. Шрифты — текстовые стили, высоты листов растут с Dynamic Type.
- `accessibilityIdentifier` на всех кнопках (`bots.*`, `botGame.*`) — для будущих UI-тестов.

## Тесты

`Tests/BotsDomainTests` (Swift Testing): `ChooseBotMoveTests` — все ветки выбора хода с заглушками `BotMoveSearchMock` и `BotRandomSourceMock`; `BotStyleTests` — интерполяция и границы стиля; `BotStrengthScaleTests` — опоры, края, монотонность стиля по рейтингу; `BlindfoldNotationTests` — разбор набранного хода (значки, рокировка, превращение, уточнение, пешки, ошибки) и `BlindfoldBotStore` (без звёзд, своя отложенная партия), `BlindfoldNotationPrefixTests` — какие начала записи возможны.

`BotUnlockTests` — открытие уровней победами.

Ещё не покрыты: `BotGameSnapshot.starsIfWon`, `BotGameOutcome.evaluate`, `FinishBotGame` (свободный бот без звёзд), `BotPickerViewModel.play` (подхват отложенной партии), `BotGameViewModel` с заглушкой `BotEngine`.
