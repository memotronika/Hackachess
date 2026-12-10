# HackaChess

Offline chess for iPhone, built for a hackathon: play against bots on the board
or blindfold, or play a friend on the same phone. No account, no network, no
subscriptions — all progress stays on the device.

| Modes | Bots and arrows | Two players | Themes |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/home.png" width="200" alt="Home screen"> | <img src="docs/screenshots/bot-arrows.png" width="200" alt="Game against a bot with arrows"> | <img src="docs/screenshots/two-players.png" width="200" alt="Two-player game"> | <img src="docs/screenshots/themes.png" width="200" alt="Piece set picker"> |

## Features

**Against bots**
- Opponents rated 200 to 2000; new levels unlock as you win.
- Up to five stars per win: each hint or takeback costs a star.
- "Custom strength": an opponent of any strength, without stars.
- Draw arrows and highlight squares to work through variations.
- Resume an unfinished game.

**Blindfold**
- No board: moves are entered in notation with a built-in keypad.
- Hold a button to peek at the board.

**Two players**
- The phone lies between the players; black pieces face the opponent.
- No engine involved; check, checkmate and draws are detected automatically.

**Settings**
- Board colors, three piece sets, coordinates, arrow color and outline.
- Five languages: English, Russian, Ukrainian, Portuguese (Brazil) and
  Spanish (Latin America).

## Running

iOS 17+, iPhone only, portrait. Built with Xcode 27.

1. Open `HackaChess.xcodeproj`.
2. To run on a device, pick your own team in Signing & Capabilities.
3. Run the `HackaChess` scheme.

The engine is [Arasan](https://github.com/jdart1/arasan-chess), embedded in the app.

## License

All rights reserved: the source code may not be used, commercially or
otherwise, without written permission. No license is granted for sounds and
images. The Arasan engine stays under its own MIT license
(`Packages/Engine/ARASAN-LICENSE.txt`). Full text: `LICENSE`.

---

# Project internals

## Modules

Four local packages in `Packages/`, copied from the author's ChessNew app.
They live on their own now: changes in ChessNew do not flow here.

| Package | Contents |
|---|---|
| `ChessCore` | Rules, positions, notation |
| `ChessUI` | Board, pieces, themes, sounds and haptics |
| `Engine` | Arasan and its neural network (MIT, license shown in the app) |
| `Bots` | Bot and blindfold modes; details in `Packages/Bots/README.md` (in Russian) |

Differences from ChessNew: premium (`BotsAccess`) is removed, game history is
not connected, and the log subsystem is `HackaChess`.

## App (`HackaChess/`)

| Folder | Contents |
|---|---|
| `App/` | `AppDependencies` (composition root), `AppLanguageStore`, `AppL10n` |
| `Shell/` | `RootView`, `HomeView`, `GameMode` |
| `Bots/` | `BotsScreen`, `BotsRouter` — plug in the `Bots` package |
| `TwoPlayers/` | `TwoPlayersView`, `TwoPlayersViewModel` — two-player game without an engine |
| `Settings/` | `SettingsView`, `ThemesView`, `LanguageView`, `LicensesView` |

## Data flow

Diagram: `DataFlow.mmd`.

1. `HackaChessApp.init()` preloads sound (`BoardSoundPlayer.preload`) and haptics
   (`BoardHapticPlayer.preload`) and creates `AppDependencies()`.
2. `AppDependencies.init(defaults:)` creates `BoardThemeStore`, `AppLanguageStore`,
   two `UserDefaultsBotProgressStore` (progress and the board game; a separate
   one for the blindfold game) and `ArasanBotEngine`.
3. `RootView` owns `path` (settings screens) and `activeMode`, and puts `locale`
   and `boardTheme` into the environment.
4. `HomeView` → `onSelect(mode)` → `activeMode` → `fullScreenCover` → `BotsScreen`
   → `makeBotPickerViewModel(router:isBlindfold:)` → `botStore(isBlindfold:)`
   → `BotPickerView`. The `twoPlayers` mode opens `TwoPlayersView` instead.
5. Leaving a bot mode: `BotsRouter.closeBots()` → `activeMode = nil`.
6. Settings: gear button → `SettingsRoute.settings` → `themes` / `language` /
   `licenses`.
7. Theme: `ThemesView` → `BoardThemeStore.select…` → UserDefaults → `RootView`
   updates `\.boardTheme`.
8. Language: `LanguageView` → `AppLanguageStore.select(code)` → UserDefaults,
   `LanguageOverride.set(code)` → `version += 1` → the stack is rebuilt, `path`
   is kept. Strings are read through swizzled `Bundle` methods.
9. Licenses: `ThirdPartyNotice.components` → `LicenseTextView` reads
   `license-arasan.txt` from the bundle.

## Two-player game

1. `RootView` → `TwoPlayersView(defaults: dependencies.defaults)` →
   `TwoPlayersViewModel(defaults:)`.
2. `init` replays the moves in `twoPlayers.moves` (stopping at the first illegal
   one), sets `presenter.rotatesBlackPieces = true` and connects to the board.
3. A move: `BoardView` gesture → `handleMoveIntent` → `ChessGame.makeMove` →
   `refresh()` (status: side to move, check, mate, draw) →
   `presenter.didApplyMove` → `save()`.
4. `takeBack()` undoes one half-move; `newGame()` erases the game (an unfinished
   one only after confirmation); "Close" → `activeMode = nil`.
5. White is always at the bottom. Black pieces, black's promotion picker and the
   top status line are rotated 180°. There are no stars and no history.

## Piece sets

`classic`, `minimal`, `cartoon`. Images are
`ChessUI/Assets.xcassets/<id>-<color>-<type>.imageset`, the list is
`PieceSet.all`, the titles are `themes.pieces.<id>`.

## What is stored in UserDefaults

| Key | Value |
|---|---|
| `bots.progress` | Stars per bot |
| `bots.activeGame` | Unfinished board game |
| `bots.blindfold.activeGame` | Unfinished blindfold game |
| `twoPlayers.moves` | Unfinished two-player game |
| `boardTheme.*` | Board theme |
| `app.language` | Chosen language (no key — follow the system) |

Deleting the app erases all of it.

## Errors

Game and storage errors are described in `Packages/Bots/README.md`. If there is
no translation for the chosen language, an error is logged (`Language`) and the
regular string is used. If the license file cannot be read, its short name is
shown.

## Tests

- `HackaChessTests`: progress survives a relaunch; a blindfold game does not
  overwrite the board game and gives no stars; the language is remembered; all
  strings are translated; the license is bundled. With the real engine: the bot
  moves, a win gives stars, hint, takeback, resign and arrows. Two players:
  black rotation, turn order, mate, takeback, restore. Images of the added piece
  sets are bundled.
- Package tests run from their folders:

```bash
xcodebuild test -scheme Bots -destination 'platform=iOS Simulator,name=iPhone 17'
```
