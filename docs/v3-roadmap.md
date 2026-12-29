# Offline Arcade 3.0 roadmap

Target: 50 offline games (the existing 19 plus 31 additions). Implement one
milestone at a time, keep the production app and its signing lineage intact.

| Milestone | Scope |
| --- | --- |
| M0 | Fix existing controls and memory-round visibility; small-screen regression coverage; scalable catalogue, categories and search; preserve IDs/storage. |
| M1 | Sudoku, Nonogram, Solitaire, Connect Four, Reversi |
| M2 | Ludo, Snakes & Ladders, Chess, Checkers, Tic-Tac-Toe |
| M3 | Hearts, Crazy Eights, Memory Cards, Pong, Air Hockey |
| M4 | Endless Runner, Platformer, Tower Defense, Space Shooter, Rhythm Tap |
| M5 | Bowling, Mini Golf, Darts, Penalty Shootout |
| M6 | Circuit Racing, Highway Dodge, Retro 3D Racing |
| M7 | Target Range, Retro Maze FPS, Alien Survival, Dungeon Crawler |
| M8 | Art, sound, accessibility, gameplay balance, device QA, verified signed APK |

## Integration contract

- Existing IDs, preferences, statistics and progression keys are stable. Append
  new entries to the registry, with a unique ID, explicit instructions and tests.
- Prefer pure Dart engines and a bounded CustomPainter playfield for realtime
  games. Frame/update logic must be independent of the display refresh rate;
  pause on background, cancel timers and release resources on exit.
- Turn-based board/card games: legal moves, deterministic seeded tests, unbiased
  local AI or pass-and-play as applicable, no real-money wagering or networking.
- Shared visual D-pad and swipe controls; 48 dp or larger touch targets when
  available, fit the board within the viewport, avoid relying on color alone.
- Racing and retro maze rendering: evaluate bounded, simple projected geometry
  and grid traversal on a low-end Android phone before building M6/M7. No new
  heavy 3D dependency until the prototype warrants it. Rendering feasibility and
  device FPS remain unverified at M0; do not market prototypes as finished games.
- All new game assets must be original or appropriately licensed; bundle offline.
- Each milestone runs analysis and all tests, with extra targeted interaction,
  layout, pause/resume, persistence and end-state checks. Physical device tests
  are separate from automated checks. Only M8 publishes a production release;
  don't regenerate the permanent v2 signing key or change the production ID.
