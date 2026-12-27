import 'package:flutter/material.dart';

import '../core/models/game_definition.dart';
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
final List<GameDefinition> gameRegistry = [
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
];

/// Looks up a game by its stable id (used by statistics / settings).
GameDefinition? gameById(String id) {
  for (final game in gameRegistry) {
    if (game.id == id) return game;
  }
  return null;
}