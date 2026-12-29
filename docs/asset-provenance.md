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

## M4 action artwork and audio

Pixel-boy / Sparklin Labs, [Superpowers Asset Packs](https://github.com/sparklinlabs/superpowers-asset-packs/tree/e8674a03ab4456802f71f848c4df79eccca23f7a), creator README explicitly licenses the assets CC0 1.0 for commercial games. Only selected visual PNGs were retrieved. Runner/Platformer use two inspected runner frames from the prehistoric caverman sheet, rock and gem; Tower Defense uses slime/bat; Space Shooter uses three ship/alien sprites. Cropped transparent frames, nearest-neighbor size limited to 48 px, RGBA data encoded in `action_sprites.dart` and cached locally. Source files and SHA-256 hashes:

- `prehistoric-platformer/characters/playable/caverman.png`: `01886bdaf7e508182fe130febcf2e5f12a001c7f3c43a3c135be2659c3db2bb4`
- `prehistoric-platformer/fx/particles/rock-particle-3.png`: `31663ec2a4087ea15e83dbdfb2f54341b62825d512a1d7caa154dc756d736021`
- `medieval-fantasy/items/gold-&-gem/gem-1.png`: `a4af46951cd3a4bd5d825352ab29b2ecd12684122ab649eab44a4dad79e1adc6`
- `medieval-fantasy/monsters/slim.png`: `68776cd6a38b60f15c27e32fc891a701c6e0a6e6465c29e24414768ba20fc15e`
- `medieval-fantasy/monsters/bat.png`: `884bb994477e9e3038d634c9c5bfa4fa311e9c1dfc4e83703249eabe2b683963`
- `space-shooter/ships/2.png`: `98b1f552c571d19b48d68ac32bf9ed469ddee58ec0ee48ec7a57e081aa7f0275`
- `space-shooter/ships/10.png`: `aced2c4b9ba7767136cf0b4ad5ef7ad9ceae20b1ccc6a208a5ba3b841ea99012`
- `space-shooter/ships/8.png`: `ddfee76106c0dd90c0ba13e25cb2d3759f2a5a7da999d2350ae7adf45aeb7852`

Kenney's author-confirmed CC0 [Pixel Platformer](https://kenney-assets.itch.io/pixel-platformer) and [Pixel Shmup](https://kenney-assets.itch.io/pixel-shmup) were also considered, but Pixel-boy's accessible individual source files suited the current art direction. Tower squares, HUDs, scenery, rhythm lanes and note art are original canvas geometry. Rhythm Tap uses the existing original synthesized pad cues as a metronome and response feedback, with freshly generated abstract rhythm charts, no imported soundtrack or protected melodies.

## M5 sports art

Checked Kenney's [Sports Pack](https://kenney.nl/assets/sports-pack) and creator's [Minigolf Kit](https://kenney-assets.itch.io/minigolf-kit) (CC0). The latter is 3D and not needed for the lightweight top-down courses. The original Sports Pack archive's extracted files are available in [ETdoFresh's Kenney mirror](https://github.com/ETdoFresh/kenney.nl/tree/master/kenney_sportspack), with the accompanying Kenney Vleugels CC0 license explicitly permitting commercial projects. Three transparent PNGs decoded losslessly into local pixel pictures in `sports_sprites.dart`:

- `PNG/Equipment/ball_bowling1.png`: `a6dd969ed7366c3eb3090dcf6173e0aecbad93e4c6e461facdcc4ca766e56263`
- `PNG/Equipment/ball_golf.png`: `f2322d6fe1fc627662dec51198119ceb7c926faa47dfbcb9ad4118ca60b9de0c`
- `PNG/Equipment/ball_soccer1.png`: `80a0c87693f8781b74ee594697c7f39b59329f9ea5b35c94d3967a6e2651fbb4`

The CC0 [OpenClipart bowling pins](https://freesvg.org/bowling-pins-colors) were also considered; original compact pins match the lane perspective better. [Poly Haven Dartboard](https://polyhaven.com/a/dartboard) (CC0 3D model) and [OpenClipart Darts Target](https://freesvg.org/darts-target-dartboard) (CC0) were considered but exact painted scoring rings keep collision and art aligned. The darts board and dart, flag, golfer course scenery, keeper, goals and trajectory indicators use original geometry, not a branded sporting kit. No remote assets at runtime.

## M6 racing art

Kenney [Racing Pack](https://kenney.nl/assets/racing-pack) (CC0 license supplied by Kenney in the pack, explicitly allowing commercial projects), accessible via the [extracted archive mirror](https://github.com/ETdoFresh/kenney.nl/tree/master/kenney_racingpack_updated). Five original top-down car PNGs inspected and size-limited to 23×42, encoded as cached local pixel pictures in `racing_sprites.dart`; Circuit Racing and Highway Dodge use these assets.

- `PNG/Cars/car_blue_1.png`: `aae03c3369f00db344182e426876bd9dc59875dc51583379fded2e469e8883cb`
- `PNG/Cars/car_green_1.png`: `22ab853d90abd969f3eafe0acd3665d255fcd2ee0a5b02ab19e1880d74e8f1e5`
- `PNG/Cars/car_red_1.png`: `18b02b61145659e5045404175778cd49d71a8f29fb12b4de3dcd8661c55141be`
- `PNG/Cars/car_yellow_1.png`: `5f67d40f787646f30befa03fa51e307d562e803ebb7450a160412bbb0ad7e937`
- `PNG/Cars/car_black_2.png`: `649648f72a17eb13173391a6f3ca93f855c3361f23008fd8d0d8d340e2cab3fa`

For Retro 3D Racing, checked Kenney's [Car Kit](https://kenney-assets.itch.io/car-kit), expressly CC0 but actual 3D meshes unnecessary; [Pay 'n' Sprite free rear-view sports car](https://patricio449.itch.io/free-pixel-sport-car-asset-2) permits commercial use but restricts resale on asset stores and provides a layered 128-pixel pack. Use original unbranded rear-view geometry instead, aligned to projected collision width. Circuit, highway, perspective road, curbs, scenery, skyline and HUD are original local geometry. No imported audio.

## M7 adventure and arcade art

Pixel-boy / Sparklin Labs [Superpowers Asset Packs](https://github.com/sparklinlabs/superpowers-asset-packs/tree/e8674a03ab4456802f71f848c4df79eccca23f7a) explicitly CC0 for commercial games. Retrieved and inspected only visual sprites: robot head/body and cursor for the sci-fi maze / arena; goblin, skeleton, cyclop, chest, first red potion frame and coin for dungeon. Transparent sprites encoded locally in `adventure_sprites.dart` (CC0, no runtime fetching). Kenney [Tiny Dungeon](https://kenney-assets.itch.io/tiny-dungeon), [Pixel Shmup](https://kenney-assets.itch.io/pixel-shmup) and [Blaster Kit](https://kenney-assets.itch.io/blaster-kit) are also creator-confirmed CC0; original neon circle geometry aligns Target Range hit areas exactly, and no 3D models or weapon artwork are needed for the sci-fi games.

Source PNG SHA-256:
- `top-down-shooter/characters/robot/head.png`: `935fde27566d9b256d16cd54bd67bd534ff66233d28a684822686a9cd1da3bad`
- `top-down-shooter/characters/robot/body.png`: `de0902cc6eeee2139ce8ff3538faf742fc91c1cd337d9c090c445be289ecb3f0`
- `top-down-shooter/hud/cursor.png`: `4913a11ead5edbcc707b29523b8c88780ebce9f5573999e1f445d9fc187db084`
- `medieval-fantasy/monsters/goblin.png`: `306ff97147da520386d1d1563dccf00194e7394f75cb6d5d0af84e6b8110e0e7`
- `medieval-fantasy/monsters/skeleton.png`: `76357139e83ddec54c629ee30c2ce70c5fbc5b8c4058b6fa70e4c65742cc6617`
- `medieval-fantasy/monsters/cyclop.png`: `de72ad2b94ab90f1df7b15792d3d846c60c19fc1c6c72c029de50e46db3e9a67`
- `medieval-fantasy/items/food-&-potion/potion.png`: `c63c27e8d4b8770fdc3374990bb07e0c0b1789acb726a60dd22fa9f1c8277012`
- `medieval-fantasy/items/gold-chest-close.png`: `c0ced82a649ee192fa906ab6140c2397a8450db2e87a5bc0cd1b4c73c56ffeab`
- `medieval-fantasy/items/gold-&-gem/coin.png`: `4e504b230a9de25df74cb6d541539fa594e7c92f70570d88cbbe776e46aa99b9`
