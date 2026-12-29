# Offline Arcade 3.0 roadmap

Target after M7 catalogue audit: 50 playable offline games (the existing 19 plus 31 active additions, including Color Clash at M2). Crazy Eights remains archived for historical records. Implement one
milestone at a time, keep the production app and its signing lineage intact.

| Milestone | Scope |
| --- | --- |
| M0 | Fix existing controls and memory-round visibility; small-screen regression coverage; scalable catalogue, categories and search; preserve IDs/storage. |
| M1 | Sudoku, Nonogram, Solitaire, Connect Four, Reversi |
| M2 | Ludo, Snakes & Ladders, Chess, Checkers, Tic-Tac-Toe, Color Clash (UNO-style) |
| M3 | Hearts, Crazy Eights, Memory Cards, Pong, Air Hockey (solo/CPU only) |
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
  are separate from automated checks. Only M8 builds Android and iOS release artifacts (subject to platform toolchain and signing availability);
  don't regenerate the permanent v2 signing key or change the production ID.

## M1 implementation notes

M1 appends five games using the existing arcade screen, stable IDs, local snapshots,
result panel, score/history and offline artwork. Sudoku generation checks uniqueness;
Nonogram validates clue equivalence rather than one hidden bitmap. Klondike supports
draw-one/draw-three, legal descending alternating runs, foundations, automatic
exposure of cards, stock recycling and undo. Connect Four and Reversi have offline
CPU and pass-and-play, legal moves, wins/draws and difficulty selection before play.
No APK or iOS build is triggered by milestone push/PR CI. Run analysis and tests
for each milestone; defer package compilation and signing to M8.

## M2 implementation notes

Six games; 30 total. Local CPU or pass-and-play as appropriate, no external services.
Chess uses pinned MIT/BSD-compatible offline rules library and CC0 piece sprites.
Ludo is a casual variant without blockades; Color Clash is an original unbranded
UNO-style variant with draw-and-pass, no stacking, legal Wild Four, handoff privacy
and four seats. Checkers follows American rules with forced capture, multiple jumps
and crowning ends the turn. Preserve existing progress. Tests only; no package builds.

## M3 implementation notes

Five solo-first additions; 35 total. Hearts supports passing, follow-suit, broken hearts, shooting the moon, cumulative points and three CPU opponents. Crazy Eights is draw-one-and-pass with wild eights. Memory Cards uses matching pairs, explicit reveal delay and adjustable board sizes. Portrait-first Pong and Air Hockey use bounded CPU opponents, drag/tap controls, fixed-size physics substeps, scoring and pause/resume snapshots. Optional same-device board play already present is retained, but no new multiplayer modes or networking. Package builds remain disabled until M8.

## M4 implementation notes

Five solo offline games; 40 total. Runner has speed-scaled obstacle spacing; Platformer uses three levels with independent held direction controls, jump, gems and three lives. Tower Defense has ten waves, build/upgrade/sell and two tower classes; the space minigame uses five waves, auto-fire, hull and visible shield/rapid pickups. Rhythm Tap has a separate start control, four lanes, three BPM settings and procedurally generated beat charts; metronome and hit cues reuse the existing original local pad sounds (no downloaded songs). Fixed-size substeps, saves and tests; no APK or iOS builds until M8.

Rhythm Tap temporarily suppresses the global background loop without modifying stored music settings; it restores the loop when leaving the game.

## M5 implementation notes

Four solo offline sports games; 44 total. Bowling uses a timed power meter, lane aim, ten frames and traditional strike/spare bonus scoring (including tenth-frame fills). Mini Golf has five layout/par challenges with bounce, terrain friction, nine-stroke limits and aim/putt or swipe. Darts has the standard numbered board, double/triple rings, bullseye and a moving timing reticle over fifteen throws. Penalty Shootout has ten kicks against a moving local CPU keeper and a visible aim/flight/result sequence. No betting, network or multiplayer systems; session snapshots preserve progress. Package builds remain deferred to M8.

## M6 implementation notes

Three offline racing games; 47 total. Circuit Racing offers three laps against three local CPU racers, automatic throttle, held steering, boost and brake, inside/outside lines, contact penalties and finishing rank (no online race). Highway Dodge is a three-lane endless survival mode with progressively faster traffic, free lanes per spawn wave, three hull points, tap/swipe/buttons and distance plus pass scoring. Retro 3D Racing is a lightweight pseudo-3D time trial with three checkpoints, road curves that push the car outward, traffic, turbo, braking, three scenery palettes and a countdown extended by checkpoint crossings. The renderer uses a bounded 36-strip perspective projection and local canvas artwork, not a 3D engine or downloaded content. Automated projection, interaction, collisions, save/restore, finishing conditions and small-screen layout checks; actual low-end phone FPS/device tests deferred to M8 since no physical device is available. No package builds until M8.

## M7 catalogue audit and implementation

Review of all 47 entries against their actual play loops: Crazy Eights and Color Clash both use rank/suit or number/color matching, wild selection, draw-and-pass and empty-hand victory. Color Clash offers richer skip/reverse/draw-card decisions and is the requested UNO-style game. Archive Crazy Eights from new play/browse, retain its rules, tests, historical ID, stats and art slot. Keep all 19 shipped v2 games. Retain Memory Grid (pattern recall), Memory Cards (pair matching), Simon Says (sequence recall); Pong (paddle/ball rally), Air Hockey (free-moving mallet/puck), Brick Breaker (level clearing); Ludo (four-token race), Snakes & Ladders (single-token luck), Connect Four (gravity), Tic-Tac-Toe (placement); all three racing games (lap competition, endless dodge, perspective time trial). Their inputs and objectives differ sufficiently. Keep 10 Second Challenge as a randomized microgame compilation, not a substitute for full-length games.

Four additions bring the playable total to 50. Target Range is a 45-second abstract neon target score attack with three waves and streak bonuses, not a realistic weapon simulation. Retro Maze FPS is a first-person grid maze with three levels, 64 bounded wall rays, depth-clipped drone sprites, handheld controls, fictional pulses and a minimap. Alien Survival is a 75-second full-arena swarm game with auto-pulses, crystal upgrades and dash; unlike Space Shooter, play is free-directional with enemies pursuing from all sides. Dungeon Crawler uses three turn-based grid floors, keys, potion healing, treasure, power upgrades and monster turns, unlike Maze Escape's real-time navigation alone. No network or new multiplayer. Device verification is deferred to M8; package builds only at final milestone.

## M8 final polishing and verification

50 playable games, stable public app ID, version 3.0.0+5. Preserve the original 19 game keys, schema 4, achievement criteria, unfinished saves, and retired Crazy Eights history. Settings uses the real catalogue count; archived game records remain visible when present. Reuse the existing original WAV soundtrack and game cues on iOS through a native audio channel with app lifecycle/interruption guards. Throttle continuously increasing realtime score feedback and autosave writes; pause, finish and exit still persist immediately. Fix monster-on-item collection; retain compact held controls and add a scroll fallback for cramped/large-text portrait layouts. Automated 320px/360px portrait, selected landscape, persistence, audio lifecycle, gameplay and mobile interactions are regression tested.

Final workflow independently checks Android and iOS: do not regenerate or substitute the v2 permanent production signer. Compare configured and actual certs against the public v2 fingerprint. Missing signing secret set yields an **unsigned** production build for private signing, no release publication; a separate temporary signer is only used for a disposable fresh emulator check. With signing credentials, test in-place v2→v3 upgrade on an emulator with a seeded Reaction session, then publish the stable APK. iOS device compile is intentionally unsigned; the simulator build is installed/launched on a hosted simulator and separately archived. Apple provisioning or App Store/TestFlight signing is not implied. Physical devices remain untested unless actually available. See final run logs rather than inferring checks from this plan.
