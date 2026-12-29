# Asset provenance

The v2 game boards, tile bevels, starfields, skyline, patterned backgrounds, and game sprites are original vector drawings implemented in Dart. They are rendered locally and require no downloads or third-party assets. No external art or fonts are included in this milestone. Audio and additional artwork are separate work.

## Audio

The original 32-step chiptune loop and nine short feedback/pad sounds are synthesized using square/triangle waves, envelopes and deterministic noise. No existing music or samples were used. All PCM WAV resources are bundled under `android/app/src/main/res/raw/`. Android playback uses the platform MediaPlayer and SoundPool, with independent volume and foreground/audio-focus handling. Other platforms use system feedback only.

## 3.0 M2 artwork and license checks

- **Chess**: SpicyGame, [Pixel Chess Pieces](https://spicygame.itch.io/chess-pieces),
  CC0 1.0 as explicitly stated on the author's page. Twelve standard piece images
  (six white, six black), each 16×16, retrieved from the page's original image URLs
  and encoded losslessly as transparent indexed pixel rows in
  `lib/games/board_games/art/chess_pixels.dart`. No external runtime loading.
  License: https://creativecommons.org/publicdomain/zero/1.0/
- **Ludo, Snakes & Ladders, Checkers, Tic-Tac-Toe**: considered
  [Kenney Board Game Icons](https://kenney-assets.itch.io/board-game-icons)
  (author page explicitly grants CC0 commercial use), but original board,
  token, dice labels, track, snake and ladder drawing is better suited to the
  existing compact pixel arcade canvas; no external files imported for these.
- **Color Clash**: considered Kenney's card pack but the download was unavailable;
  custom color/symbol faces are drawn locally without official UNO brand names,
  logos, artwork or card-face layout. No licensed brand affiliation claimed.
- **Chess rules**: pinned chess_controller 0.8.1, no runtime dependencies,
  [package license](https://pub.dev/packages/chess_controller/license)
  (MIT notice retained in docs/licenses). Archive hash in pubspec.lock.
  Upstream chess.js notice retained separately for attribution.
- All assets bundled offline. Future M3–M7 asset choices must be independently
  checked for commercial redistribution and attribution before integration;
  no paywalled or unknown-license assets, no music from protected games.

Chess source PNG SHA-256 values (author-provided originals, encoded in Dart):

- `bishop0.png`: `2ed98e2715024890f3fe58e9970238539eff8f8176f249496e90aaa6cc019ff5`
- `bishop1.png`: `5236d94ed84971ea5ea384ddafbc8a240017fb90e89b68a932049975c7500ec2`
- `king0.png`: `a3280b075b45f92041f5eb0d76e61065cae08721ab37bff7d11b05e56dd727a3`
- `king1.png`: `50ebb9899ffef8c1ae809dd6ebba4f221f3d1f3805e6827a1bcedb6cdfa555ae`
- `knight0.png`: `3773fd8265b73154a807cf316c99cfd320163553d676073e7f25c382566137e1`
- `knight1.png`: `58998c5396a33aedcffa02647f5ad6ec29b7444312b668e2599e77edeea2ecc3`
- `pawn0.png`: `25b048f0e269525e0f9e31c715d3d607b2621d0555fa88013f2dd381e1232db5`
- `pawn1.png`: `8b26441fff64aed2ff1dc7672047e0330963440741239d382ba24fde3b4a0344`
- `queen0.png`: `480e4d26eefaa6234284284a8cb037b3ffb0d4c60acd007a84b9faab09373d64`
- `queen1.png`: `bbfa2b8d4bd79299bbc1d33a87313db3816734393f961415af62469dda7350e8`
- `rook0.png`: `0bd49ed8dbf2da339c513d9bc90bda0d7e1d3bf7634ddfc43ab9ff3871552f83`
- `rook1.png`: `03005f4a943ca9516b54fd6de5d6c166bda6b2a4001230542e7d112b26d5fa57`

## 3.0 M3 artwork and license checks

- **Hearts, Crazy Eights, Memory Cards and Solitaire**: [Cards! by SpicyGame](https://spicygame.itch.io/cards), explicitly CC0 1.0 on creator page. The author's [original transparent sprite sheet](https://img.itch.zone/aW1hZ2UvMjE4MDE1NC8xNzU2MDg5OS5wbmc=/original/yeHksX.png) contains all 52 standard faces (27 by 34 pixels) and card backs. Exact crops (club/diamond/heart/spade order, one blue back) converted losslessly into indexed pixel rows, rendered with cached local pictures. No remote loading. Source PNG SHA-256: `ad7da537f7b92d73b5adc88be9ea59c601f9ca75c2cd9b3cb171cc48e78c1b5f`.
- **Pong and Air Hockey**: checked [Rad Potato Ultimate Game Component Kit](https://rad-potato.itch.io/pixel-perfect-ultimate-game-component-kit), which permits commercial game use but lists sports assets as planned rather than present. Use original geometric paddle, table, puck and ball art to keep game visuals sharp, responsive and consistent with the arcade cabinet. No unverified asset imported.
