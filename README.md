# Offline Arcade

> Think. Tap. Repeat.

**Version 3.0.0:** 50 playable offline arcade and puzzle games, with retro artwork, rewards, offline modes and original mobile audio.

A minimalist, **offline-first** collection of tiny puzzle and logic games for
Flutter. Open the app → pick a game → play immediately → get a score → try
again.

No internet, no accounts, no cloud services, no ads. Every score, statistic,
level and setting lives on the device — the app works in airplane mode, on
power outages, in waiting rooms, anywhere.

## Demo

![Original v1 app demo](demo.jpeg)

The image above is from the original version, not v2.0.0.

## Games

| # | Game | Category | What you do |
|---|------|----------|-------------|
| 1 | **Reaction** | Reflex | Tap the instant the screen turns green (5 rounds, ms precision) |
| 2 | **Memory Grid** | Memory | Memorize a 3×3 → 4×4 → 5×5 pattern, then reproduce it |
| 3 | **Number Rush** | Numbers | Tap 1 → 2 → 3 → … before the timer runs out |
| 4 | **Color Match** | Focus | Stroop-style: tap the color *or* the word — read the rule |
| 5 | **Odd One Out** | Focus | Spot the single item that differs (shape, size, shade, …) |
| 6 | **Connect** | Logic | Tap numbered nodes in order; the path draws itself |
| 7 | **Quick Math** | Numbers | 10 mental-arithmetic questions, easy → division |
| 8 | **Pattern** | Logic | What comes next? Alternations, cycles, series, rotations… |
| 9 | **Number Merge** | Numbers | Swipe to merge equal tiles (with undo & restart) |
| 10 | **10 Second Challenge** | Reflex | A new random micro-game every 10 seconds — tap, memorize, count, hunt |

Additional v2 games: Snake, Block Puzzle, Brick Breaker, Minesweeper, Color Sort, Bubble Shooter, Simon Says, Maze Escape and Tower Stack. Their engines live in `lib/games/arcade_v2/`; they share explicit Start, Pause/Resume and Restart controls.

All games are registered in a single central list
(`lib/games/game_registry.dart`) — adding a game means adding one entry, and
the home screen, statistics and settings pick it up automatically.

### 3.0 development roadmap

The milestone branch adds Sudoku, Nonogram, Klondike Solitaire, Connect Four and Reversi
plus Ludo, Snakes & Ladders, Chess, Checkers, Tic-Tac-Toe and Color Clash, plus Hearts, Memory Cards, Pong and Air Hockey; Endless Runner, Platformer, Tower Defense, Space Shooter and Rhythm Tap; Bowling, Mini Golf, Darts and Penalty Shootout; Circuit Racing, Highway Dodge and Retro 3D Racing; Target Range, Retro Maze FPS, Alien Survival and Dungeon Crawler (50 playable games). Crazy Eights is archived from the browse catalogue because of overlap with Color Clash; its historical ID and source remain available.
The 2.0.0 release remains available as the original 19-game baseline.
See [v3 roadmap](docs/v3-roadmap.md). Offline CPU/pass-and-play games do not require an API.
M0–M7 milestone CI ran analysis/tests only. M8 adds a separate Android signed-release path and unsigned iOS device/simulator build checks.

## Features

- **Completely offline** — zero network permissions, zero network code.
- **Material 3** light / dark / system themes, defaulting to system.
- **Four tabs**: Home (featured + quick play), Games (category filters),
  Rewards, Stats (all stored on device). Settings is accessible from Home.
- **Local persistence** through a thin `LocalStorage` wrapper over
  SharedPreferences: best scores, best levels, streaks, sessions, total play
  time, sound and theme preferences.
- **Shared result panel** with score breakdown and a NEW BEST! animation.
- **Sound, music & haptics** are independent settings. Original mobile audio is bundled; platforms without native playback use system feedback.
- **Lifecycle-safe**: every game cancels timers when the app backgrounds and
  resets cleanly on return; rapid taps and restarts are guarded.
- **Automated tests**: unit + widget tests covering game logic, scoring, win/lose
  conditions, difficulty progression, persistence and screen rendering.

## Architecture

```
lib/
  main.dart                 Entry point (initializes storage)
  app/                      Root widget + Material 3 theme
  core/
    storage/                LocalStorage abstraction (SharedPreferences)
    models/                 GameDefinition model
    services/               SoundService, SettingsController
    widgets/                GameScaffold, result panel, HUD, shape glyphs
  games/
    game_registry.dart      ← the single list of all games
    <game>/                 <game>_game.dart (pure logic) +
                            <game>_screen.dart (widgets)
  home/  games/  rewards/  statistics/    The four tabs
  settings/                 Settings route
```

Game logic lives in pure Dart classes (no timers, injected `Random`) so it can
be unit-tested without widgets; screens own timers, animation and sound.

## Running

The project is pinned via FVM to Flutter 3.47.2 (see `.fvmrc`):

```bash
fvm flutter pub get
fvm flutter run          # on a connected device/emulator
fvm flutter test         # run the test suite
fvm flutter analyze
```

Only two packages are used beyond the Flutter SDK:
[`shared_preferences`](https://pub.dev/packages/shared_preferences) for local
storage and `flutter_lints` for analysis.

## Android release and upgrades

The production APK retains the original application ID (`com.offlinearcade.offline_games`) and uses version 3.0.0 (code 5). The signed-release workflow publishes to GitHub Releases only after passing tests, validating the signature against the published v2 permanent certificate and checking the APK's identity and permissions. Version 2.0.0 starts a new signing lineage: uninstall the old v1 app before installing v2, which removes v1's local data. Future releases must reuse the permanent v2 key. A separately installable preview remains an optional development-branch artifact, not the production release. See [release checklist](docs/v2-release-checklist.md).
