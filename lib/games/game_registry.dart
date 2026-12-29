import 'package:flutter/material.dart';

import '../core/models/game_definition.dart';
import 'arcade_v2/arcade_screen.dart';
import 'arcade_v2/snake.dart';
import 'arcade_v2/block_puzzle.dart';
import 'arcade_v2/brick_breaker.dart';
import 'arcade_v2/minesweeper.dart';
import 'arcade_v2/color_sort.dart';
import 'arcade_v2/bubble_shooter.dart';
import 'arcade_v2/simon_says.dart';
import 'arcade_v2/maze_escape.dart';
import 'arcade_v2/tower_stack.dart';
import 'classics/sudoku.dart';
import 'classics/nonogram.dart';
import 'classics/solitaire.dart';
import 'classics/connect_four.dart';
import 'classics/reversi.dart';
import 'board_games/ludo.dart';
import 'board_games/snakes_ladders.dart';
import 'board_games/chess_game.dart';
import 'board_games/checkers.dart';
import 'board_games/tic_tac_toe.dart';
import 'card_games/color_clash.dart';
import 'card_games/hearts.dart';
import 'card_games/crazy_eights.dart';
import 'card_games/memory_cards.dart';
import 'sports/pong.dart';
import 'sports/air_hockey.dart';
import 'sports/bowling.dart';
import 'sports/mini_golf.dart';
import 'sports/darts.dart';
import 'sports/penalty_shootout.dart';
import 'racing/circuit_racing.dart';
import 'racing/highway_dodge.dart';
import 'racing/retro_3d_racing.dart';
import 'adventure/target_range.dart';
import 'adventure/retro_maze_fps.dart';
import 'adventure/alien_survival.dart';
import 'adventure/dungeon_crawler.dart';
import 'action/endless_runner.dart';
import 'action/platformer.dart';
import 'action/tower_defense.dart';
import 'action/space_shooter.dart';
import 'action/rhythm_tap.dart';
import 'color_match/color_match_screen.dart';
import 'connect/connect_screen.dart';
import 'memory_grid/memory_grid_screen.dart';
import 'number_merge/number_merge_screen.dart';
import 'number_rush/number_rush_screen.dart';
import 'odd_one_out/odd_one_out_screen.dart';
import 'pattern/pattern_screen.dart';
import 'quick_math/quick_math_screen.dart';
import 'reaction/reaction_screen.dart';
import 'ten_second/ten_second_screen.dart';

/// The full collection of games. The home screen, stats and settings all read
/// from this single list — adding a game means adding one entry here.
final List<GameDefinition> _allGameDefinitions = [
  GameDefinition(
    id: ReactionScreen.gameId,
    title: 'Reaction',
    description: 'How fast can you react?',
    icon: Icons.bolt,
    category: GameCategory.reflex,
    difficulty: GameDifficulty.easy,
    instruction: 'Tap the moment the screen turns green.',
    bestIsLower: true,
    builder: (_) => const ReactionScreen(),
  ),
  GameDefinition(
    id: MemoryGridScreen.gameId,
    title: 'Memory Grid',
    description: 'Remember patterns and numbered sequences.',
    icon: Icons.grid_on,
    category: GameCategory.memory,
    difficulty: GameDifficulty.easy,
    instruction: 'Memorize the highlighted cells, then tap them.',
    builder: (_) => const MemoryGridScreen(),
  ),
  GameDefinition(
    id: NumberRushScreen.gameId,
    title: 'Number Rush',
    description: 'Count up, reverse and race shifting tiles.',
    icon: Icons.tag,
    category: GameCategory.numbers,
    difficulty: GameDifficulty.medium,
    instruction: 'Tap the numbers from 1 to 9 as fast as possible.',
    builder: (_) => const NumberRushScreen(),
  ),
  GameDefinition(
    id: ColorMatchScreen.gameId,
    title: 'Color Match',
    description: 'Follow the rule, not the word.',
    icon: Icons.palette,
    category: GameCategory.focus,
    difficulty: GameDifficulty.medium,
    instruction: 'Tap the color or the word — read the rule first!',
    builder: (_) => const ColorMatchScreen(),
  ),
  GameDefinition(
    id: OddOneOutScreen.gameId,
    title: 'Odd One Out',
    description: 'Spot the one that is different.',
    icon: Icons.workspaces_outline,
    category: GameCategory.focus,
    difficulty: GameDifficulty.medium,
    instruction: 'Find and tap the one item that is different.',
    builder: (_) => const OddOneOutScreen(),
  ),
  GameDefinition(
    id: ConnectScreen.gameId,
    title: 'Connect',
    description: 'Link the nodes in order.',
    icon: Icons.account_tree,
    category: GameCategory.logic,
    difficulty: GameDifficulty.medium,
    instruction: 'Tap the nodes from 1 to N in order.',
    builder: (_) => const ConnectScreen(),
  ),
  GameDefinition(
    id: QuickMathScreen.gameId,
    title: 'Quick Math',
    description: 'Add, subtract, multiply… fast.',
    icon: Icons.calculate,
    category: GameCategory.numbers,
    difficulty: GameDifficulty.easy,
    instruction: 'Pick the correct answer before time runs out.',
    builder: (_) => const QuickMathScreen(),
  ),
  GameDefinition(
    id: PatternScreen.gameId,
    title: 'Pattern',
    description: 'What comes next?',
    icon: Icons.linear_scale,
    category: GameCategory.logic,
    difficulty: GameDifficulty.medium,
    instruction: 'Study the sequence and pick what comes next.',
    builder: (_) => const PatternScreen(),
  ),
  GameDefinition(
    id: NumberMergeScreen.gameId,
    title: 'Number Merge',
    description: 'Merge tiles, undo and resume anytime.',
    icon: Icons.view_module,
    category: GameCategory.numbers,
    difficulty: GameDifficulty.medium,
    instruction: 'Swipe to slide tiles. Merge equal numbers.',
    builder: (_) => const NumberMergeScreen(),
  ),
  GameDefinition(
    id: TenSecondScreen.gameId,
    title: '10 Second Challenge',
    description: 'A new micro-game every 10 seconds.',
    icon: Icons.timer,
    category: GameCategory.reflex,
    difficulty: GameDifficulty.hard,
    instruction: 'Complete each challenge before the timer hits zero.',
    builder: (_) => const TenSecondScreen(),
  ),
  GameDefinition(
    id: 'snake', title: 'Snake', description: 'Eat fruit and dodge obstacles.',
    icon: Icons.sports_esports, category: GameCategory.reflex, difficulty: GameDifficulty.medium,
    instruction: 'Swipe on the board or use the D-pad to steer.', builder: (_) => ArcadeScreen(create: SnakeEngine.new),
  ),
  GameDefinition(
    id: 'block_puzzle', title: 'Block Puzzle', description: 'Fit blocks and clear complete lines.',
    icon: Icons.view_module, category: GameCategory.logic, difficulty: GameDifficulty.easy,
    instruction: 'Place shapes to clear rows or columns.', builder: (_) => ArcadeScreen(create: BlockPuzzleEngine.new),
  ),
  GameDefinition(
    id: 'brick_breaker', title: 'Brick Breaker', description: 'Bounce the ball through space bricks.',
    icon: Icons.sports_esports, category: GameCategory.reflex, difficulty: GameDifficulty.medium,
    instruction: 'Move the paddle and clear all bricks.', builder: (_) => ArcadeScreen(create: BrickBreakerEngine.new),
  ),
  GameDefinition(
    id: 'minesweeper', title: 'Minesweeper', description: 'Reveal safe cells and mark mines.',
    icon: Icons.flag, category: GameCategory.logic, difficulty: GameDifficulty.medium,
    instruction: 'Reveal safe squares, flag hidden mines.', builder: (_) => ArcadeScreen(create: MinesweeperEngine.new),
  ),
  GameDefinition(
    id: 'color_sort', title: 'Color Sort', description: 'Sort potions into matching bottles.',
    icon: Icons.science, category: GameCategory.logic, difficulty: GameDifficulty.medium,
    instruction: 'Pour one color unit at a time.', builder: (_) => ArcadeScreen(create: ColorSortEngine.new),
  ),
  GameDefinition(
    id: 'bubble_shooter', title: 'Bubble Shooter', description: 'Aim, bounce and pop matching bubbles.',
    icon: Icons.bubble_chart, category: GameCategory.focus, difficulty: GameDifficulty.medium,
    instruction: 'Match three bubbles to clear clusters.', builder: (_) => ArcadeScreen(create: BubbleShooterEngine.new),
  ),
  GameDefinition(
    id: 'simon_says', title: 'Simon Says', description: 'Repeat glowing memory sequences.',
    icon: Icons.grid_on, category: GameCategory.memory, difficulty: GameDifficulty.easy,
    instruction: 'Watch the lights, then repeat them.', builder: (_) => ArcadeScreen(create: SimonSaysEngine.new),
  ),
  GameDefinition(
    id: 'maze_escape', title: 'Maze Escape', description: 'Explore generated pixel dungeons.',
    icon: Icons.route, category: GameCategory.logic, difficulty: GameDifficulty.medium,
    instruction: 'Collect gems and find the exit.', builder: (_) => ArcadeScreen(create: MazeEscapeEngine.new),
  ),
  GameDefinition(
    id: 'tower_stack', title: 'Tower Stack', description: 'Time each drop to build a skyscraper.',
    icon: Icons.layers, category: GameCategory.reflex, difficulty: GameDifficulty.medium,
    instruction: 'Drop moving blocks onto the tower.', builder: (_) => ArcadeScreen(create: TowerStackEngine.new),
  ),
  GameDefinition(
    id: 'sudoku', title: 'Sudoku', description: 'Fill the classic 9×9 number puzzle.',
    icon: Icons.grid_on, category: GameCategory.logic, difficulty: GameDifficulty.medium,
    instruction: 'Fill rows, columns and boxes with digits 1–9.', builder: (_) => ArcadeScreen(create: SudokuEngine.new),
  ),
  GameDefinition(
    id: 'nonogram', title: 'Nonogram', description: 'Reveal a picture from numerical clues.',
    icon: Icons.grid_view, category: GameCategory.logic, difficulty: GameDifficulty.medium,
    instruction: 'Match the row and column clues.', builder: (_) => ArcadeScreen(create: NonogramEngine.new),
  ),
  GameDefinition(
    id: 'solitaire', title: 'Solitaire', description: 'Classic Klondike with draw-one and draw-three.',
    icon: Icons.style, category: GameCategory.cards, difficulty: GameDifficulty.medium,
    instruction: 'Build four suit foundations from ace to king.', builder: (_) => ArcadeScreen(create: SolitaireEngine.new),
  ),
  GameDefinition(
    id: 'connect_four', title: 'Connect Four', description: 'Drop discs against a CPU or a friend.',
    icon: Icons.circle, category: GameCategory.board, difficulty: GameDifficulty.easy,
    instruction: 'Connect four discs in a row.', builder: (_) => ArcadeScreen(create: ConnectFourEngine.new),
  ),
  GameDefinition(
    id: 'reversi', title: 'Reversi', description: 'Trap and flip discs in a strategic board game.',
    icon: Icons.radio_button_checked, category: GameCategory.board, difficulty: GameDifficulty.medium,
    instruction: 'Capture discs and finish with the most.', builder: (_) => ArcadeScreen(create: ReversiEngine.new),
  ),
  GameDefinition(
    id: 'ludo', title: 'Ludo', description: 'Race four tokens in a casual four-color board game.',
    icon: Icons.casino, category: GameCategory.board, difficulty: GameDifficulty.medium,
    instruction: 'Roll six to leave base and bring every token home.', builder: (_) => ArcadeScreen(create: LudoEngine.new),
  ),
  GameDefinition(
    id: 'snakes_ladders', title: 'Snakes & Ladders', description: 'Climb ladders and dodge snakes in a dice race.',
    icon: Icons.trending_up, category: GameCategory.board, difficulty: GameDifficulty.easy,
    instruction: 'Roll the exact number to reach square 100.', builder: (_) => ArcadeScreen(create: SnakesLaddersEngine.new),
  ),
  GameDefinition(
    id: 'chess', title: 'Chess', description: 'Classic legal chess with an offline CPU or local opponent.',
    icon: Icons.psychology, category: GameCategory.board, difficulty: GameDifficulty.hard,
    instruction: 'Checkmate the opposing king.', builder: (_) => ArcadeScreen(create: ChessEngine.new),
  ),
  GameDefinition(
    id: 'checkers', title: 'Checkers', description: 'Capture pieces with mandatory jumps and kings.',
    icon: Icons.circle, category: GameCategory.board, difficulty: GameDifficulty.medium,
    instruction: 'Jump opponents and crown your pieces.', builder: (_) => ArcadeScreen(create: CheckersEngine.new),
  ),
  GameDefinition(
    id: 'tic_tac_toe', title: 'Tic-Tac-Toe', description: 'Three in a row, CPU or local play.',
    icon: Icons.grid_3x3, category: GameCategory.board, difficulty: GameDifficulty.easy,
    instruction: 'Match three X or O marks.', builder: (_) => ArcadeScreen(create: TicTacToeEngine.new),
  ),
  GameDefinition(
    id: 'color_clash', title: 'Color Clash', description: 'UNO-style color and rank shedding with original cards.',
    icon: Icons.style, category: GameCategory.cards, difficulty: GameDifficulty.medium,
    instruction: 'Match color or symbol and empty your hand first.', builder: (_) => ArcadeScreen(create: ColorClashEngine.new),
  ),
  GameDefinition(
    id: 'hearts', title: 'Hearts', description: 'Avoid point cards against three offline CPU players.',
    icon: Icons.favorite, category: GameCategory.cards, difficulty: GameDifficulty.medium,
    instruction: 'Follow suit and finish with the fewest points.', builder: (_) => ArcadeScreen(create: HeartsEngine.new),
  ),
  GameDefinition(
    id: 'crazy_eights', title: 'Crazy Eights', description: 'A classic wild-eight card game against the CPU.',
    icon: Icons.style, category: GameCategory.cards, difficulty: GameDifficulty.easy,
    instruction: 'Match suit or rank to empty your hand.', builder: (_) => ArcadeScreen(create: CrazyEightsEngine.new),
  ),
  GameDefinition(
    id: 'memory_cards', title: 'Memory Cards', description: 'Flip and match pairs of pixel-art cards.',
    icon: Icons.dashboard, category: GameCategory.memory, difficulty: GameDifficulty.easy,
    instruction: 'Find every matching pair in as few tries as possible.', builder: (_) => ArcadeScreen(create: MemoryCardsEngine.new),
  ),
  GameDefinition(
    id: 'pong', title: 'Pong', description: 'Classic paddle action against an offline CPU.',
    icon: Icons.sports_tennis, category: GameCategory.sports, difficulty: GameDifficulty.medium,
    instruction: 'Drag the bottom paddle and reach seven points.', builder: (_) => ArcadeScreen(create: PongEngine.new),
  ),
  GameDefinition(
    id: 'air_hockey', title: 'Air Hockey', description: 'Strike the puck into the CPU goal.',
    icon: Icons.sports_hockey, category: GameCategory.sports, difficulty: GameDifficulty.medium,
    instruction: 'Drag your mallet and score five goals.', builder: (_) => ArcadeScreen(create: AirHockeyEngine.new),
  ),
  GameDefinition(
    id: 'endless_runner', title: 'Endless Runner', description: 'Jump over obstacles as the pace increases.',
    icon: Icons.directions_run, category: GameCategory.action, difficulty: GameDifficulty.medium,
    instruction: 'Tap to jump and run as far as possible.', builder: (_) => ArcadeScreen(create: EndlessRunnerEngine.new),
  ),
  GameDefinition(
    id: 'platformer', title: 'Platformer', description: 'Explore three side-scrolling levels.',
    icon: Icons.terrain, category: GameCategory.adventure, difficulty: GameDifficulty.medium,
    instruction: 'Hold direction, jump gaps, collect gems and reach the flag.', builder: (_) => ArcadeScreen(create: PlatformerEngine.new),
  ),
  GameDefinition(
    id: 'tower_defense', title: 'Tower Defense', description: 'Build and upgrade towers through ten waves.',
    icon: Icons.castle, category: GameCategory.strategy, difficulty: GameDifficulty.hard,
    instruction: 'Defend the exit with strategically placed towers.', builder: (_) => ArcadeScreen(create: TowerDefenseEngine.new),
  ),
  GameDefinition(
    id: 'space_shooter', title: 'Space Shooter', description: 'Dodge drones and clear a five-wave arcade campaign.',
    icon: Icons.rocket_launch, category: GameCategory.action, difficulty: GameDifficulty.medium,
    instruction: 'Drag to move; auto-fire and collect visible power-ups.', builder: (_) => ArcadeScreen(create: SpaceShooterEngine.new),
  ),
  GameDefinition(
    id: 'rhythm_tap', title: 'Rhythm Tap', description: 'Hit notes in four lanes to the original beat.',
    icon: Icons.music_note, category: GameCategory.rhythm, difficulty: GameDifficulty.medium,
    instruction: 'Tap lanes as notes hit the line to build your combo.', builder: (_) => ArcadeScreen(create: RhythmTapEngine.new),
  ),
  GameDefinition(
    id: 'bowling', title: 'Bowling', description: 'Ten-frame bowling with strike and spare bonuses.',
    icon: Icons.sports, category: GameCategory.sports, difficulty: GameDifficulty.medium,
    instruction: 'Tap the lane to aim and roll at the right power.', builder: (_) => ArcadeScreen(create: BowlingEngine.new),
  ),
  GameDefinition(
    id: 'mini_golf', title: 'Mini Golf', description: 'Five courses with cushions, sand and a par challenge.',
    icon: Icons.golf_course, category: GameCategory.sports, difficulty: GameDifficulty.medium,
    instruction: 'Aim and putt or swipe to sink the ball.', builder: (_) => ArcadeScreen(create: MiniGolfEngine.new),
  ),
  GameDefinition(
    id: 'darts', title: 'Darts', description: 'Fifteen darts on a numbered score-attack board.',
    icon: Icons.adjust, category: GameCategory.sports, difficulty: GameDifficulty.medium,
    instruction: 'Aim, time your throw and hit high-value rings.', builder: (_) => ArcadeScreen(create: DartsEngine.new),
  ),
  GameDefinition(
    id: 'penalty_shootout', title: 'Penalty Shootout', description: 'Ten kicks against a moving offline CPU goalkeeper.',
    icon: Icons.sports_soccer, category: GameCategory.sports, difficulty: GameDifficulty.medium,
    instruction: 'Aim at the goal and time the kick.', builder: (_) => ArcadeScreen(create: PenaltyShootoutEngine.new),
  ),
  GameDefinition(
    id: 'circuit_racing', title: 'Circuit Racing', description: 'Three laps on a top-down circuit against three CPU rivals.',
    icon: Icons.sports_motorsports, category: GameCategory.racing, difficulty: GameDifficulty.medium,
    instruction: 'Hold steering, boost and brake to overtake rivals.', builder: (_) => ArcadeScreen(create: CircuitRacingEngine.new),
  ),
  GameDefinition(
    id: 'highway_dodge', title: 'Highway Dodge', description: 'Endless three-lane traffic dodging at increasing speeds.',
    icon: Icons.directions_car, category: GameCategory.racing, difficulty: GameDifficulty.medium,
    instruction: 'Tap or swipe to change lanes and survive traffic.', builder: (_) => ArcadeScreen(create: HighwayDodgeEngine.new),
  ),
  GameDefinition(
    id: 'retro_3d_racing', title: 'Retro 3D Racing', description: 'Race the clock on a curved pseudo-3D road.',
    icon: Icons.speed, category: GameCategory.racing, difficulty: GameDifficulty.medium,
    instruction: 'Steer through curves, turbo past traffic and cross checkpoints.', builder: (_) => ArcadeScreen(create: Retro3DRacingEngine.new),
  ),
  GameDefinition(
    id: 'target_range', title: 'Target Range', description: 'Tap glowing targets in a three-wave score attack.',
    icon: Icons.adjust, category: GameCategory.reflex, difficulty: GameDifficulty.medium,
    instruction: 'Tap targets before they vanish and build a combo.', builder: (_) => ArcadeScreen(create: TargetRangeEngine.new),
  ),
  GameDefinition(
    id: 'retro_maze_fps', title: 'Retro Maze FPS', description: 'Explore three lightweight first-person sci-fi mazes.',
    icon: Icons.view_in_ar, category: GameCategory.action, difficulty: GameDifficulty.medium,
    instruction: 'Steer, pulse drones and reach the glowing exit.', builder: (_) => ArcadeScreen(create: RetroMazeFpsEngine.new),
  ),
  GameDefinition(
    id: 'alien_survival', title: 'Alien Survival', description: 'Survive a 75-second arena swarm with crystal upgrades.',
    icon: Icons.public, category: GameCategory.action, difficulty: GameDifficulty.medium,
    instruction: 'Drag to move; repel aliens, collect crystals and upgrade.', builder: (_) => ArcadeScreen(create: AlienSurvivalEngine.new),
  ),
  GameDefinition(
    id: 'dungeon_crawler', title: 'Dungeon Crawler', description: 'Three turn-based dungeons with monsters, potions and treasure.',
    icon: Icons.castle, category: GameCategory.adventure, difficulty: GameDifficulty.medium,
    instruction: 'Move one tile at a time, battle monsters and find keys.', builder: (_) => ArcadeScreen(create: DungeonCrawlerEngine.new),
  ),
];

// Preserve IDs and original artwork order for archived records. Crazy Eights
// overlaps with the richer Color Clash; omit only from the playable catalogue.
const retiredGameIds = {'crazy_eights'};
final List<GameDefinition> gameRegistry = List.unmodifiable(
  _allGameDefinitions.where((game) => !retiredGameIds.contains(game.id)),
);
int gameArtIndex(String id) => _allGameDefinitions.indexWhere((game) => game.id == id);

/// Looks up a game by its stable id (used by statistics / settings).
GameDefinition? gameById(String id) {
  for (final game in _allGameDefinitions) {
    if (game.id == id) return game;
  }
  return null;
}
/// Show categories only when playable entries exist, so planned genres never
/// appear as empty or nonfunctional choices.
List<GameCategory> get playableCategories => GameCategory.values.where(
  (category) => gameRegistry.any((game) => game.category == category),
).toList(growable: false);

List<GameDefinition> browseGames({GameCategory? category, String query = ''}) {
  final words = query.trim().toLowerCase().split(RegExp(r'\s+'));
  return gameRegistry.where((game) {
    if (category != null && game.category != category) return false;
    final searchable = '${game.title} ${game.description} ${game.category.label}'.toLowerCase();
    return words.every(searchable.contains);
  }).toList(growable: false);
}

/// The original production collection. Keep its existing achievements earned
/// even as later milestones append more games.
List<GameDefinition> get legacyGames => gameRegistry.take(19).toList(growable: false);
