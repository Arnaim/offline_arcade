import 'package:flutter/material.dart';

import '../../core/models/game_definition.dart';

/// Central color constants.
///
/// Screens should prefer `Theme.of(context).colorScheme` tokens for UI
/// chrome; these constants carry the brand seed, per-game accent palette and
/// the shared semantic feedback colors used across games.
abstract final class AppColors {
  /// Punchy violet used as the Material 3 seed for both themes.
  static const Color seed = Color(0xFF7252C7);

  /// Dark theme scaffold background.
  static const Color darkBackground = Color(0xFF10101C);

  /// Light theme scaffold background.
  static const Color lightBackground = Color(0xFFFFF5DF);

  static const midnight = Color(0xFF10101C);
  static const cabinet = Color(0xFF24213E);
  static const gold = Color(0xFFFBBF24);
  static const cyan = Color(0xFF67E8F9);
  static const pink = Color(0xFFF472B6);
  static const mint = Color(0xFF86EFAC);

  /// Feedback color for correct answers / success.
  static const Color correct = Color(0xFF22C55E);

  /// Feedback color for wrong answers / errors.
  static const Color wrong = Color(0xFFEF4444);

  /// Feedback color for neutral highlights (e.g. the reaction "waiting" state).
  static const Color waiting = Color(0xFFF59E0B);

  /// Signature accent for each game, in registry order. One hue per game so
  /// cards, chips and badges stay recognizable across the app.
  static const List<Color> gameAccents = [
    Color(0xFFF97316), // Reaction       — orange
    Color(0xFF8B5CF6), // Memory Grid    — violet
    Color(0xFFEC4899), // Number Rush    — pink
    Color(0xFF10B981), // Color Match    — emerald
    Color(0xFF3B82F6), // Odd One Out    — blue
    Color(0xFF06B6D4), // Connect        — cyan
    Color(0xFFEAB308), // Quick Math     — yellow
    Color(0xFFF43F5E), // Pattern        — rose
    Color(0xFF14B8A6), // Number Merge   — teal
    Color(0xFFA855F7), // 10s Challenge  — purple
    Color(0xFF49DCA2),
    Color(0xFFFFCB59),
    Color(0xFF61A8FF),
    Color(0xFFF084C8),
    Color(0xFF4BC4A7),
    Color(0xFFE274D5),
    Color(0xFFBA8BFF),
    Color(0xFFD89B51),
    Color(0xFFFF9A58),
    Color(0xFF67E8F9), // Sudoku
    Color(0xFFF472B6), // Nonogram
    Color(0xFFFFE0A1), // Solitaire
    Color(0xFFFFCB59), // Connect Four
    Color(0xFF86EFAC), // Reversi
    Color(0xFFFBBF24), // Ludo
    Color(0xFF86EFAC), // Snakes & Ladders
    Color(0xFFFFE0A1), // Chess
    Color(0xFFE6B54D), // Checkers
    Color(0xFF67E8F9), // Tic-Tac-Toe
    Color(0xFFD84A79), // Color Clash
    Color(0xFFF472B6), // Hearts
    Color(0xFF67E8F9), // Crazy Eights
    Color(0xFFBA8BFF), // Memory Cards
    Color(0xFF67E8F9), // Pong
    Color(0xFF86EFAC), // Air Hockey
    Color(0xFF86EFAC), // Endless Runner
    Color(0xFFFFCB59), // Platformer
    Color(0xFFE6B54D), // Tower Defense
    Color(0xFF67E8F9), // Space Shooter
    Color(0xFFF472B6), // Rhythm Tap
    Color(0xFFFFB45E), // Bowling
    Color(0xFF86EFAC), // Mini Golf
    Color(0xFFF084C8), // Darts
    Color(0xFF67E8F9), // Penalty Shootout
    Color(0xFFFFCB59), // Circuit Racing
    Color(0xFF67E8F9), // Highway Dodge
    Color(0xFFF084C8), // Retro 3D Racing
    Color(0xFFFFCB59), // Target Range
    Color(0xFF67E8F9), // Retro Maze FPS
    Color(0xFF86EFAC), // Alien Survival
    Color(0xFFE6B54D), // Dungeon Crawler
  ];

  /// Accent for a game at [index] in the registry (wraps safely).
  static Color accentFor(int index) => gameAccents[index % gameAccents.length];

  /// Exhaustive category palette independent of registry/enum order.
  static Color categoryAccent(GameCategory category) => switch (category) {
    GameCategory.reflex => const Color(0xFFF97316),
    GameCategory.memory => const Color(0xFF8B5CF6),
    GameCategory.numbers => const Color(0xFFEC4899),
    GameCategory.logic => const Color(0xFF06B6D4),
    GameCategory.focus => const Color(0xFF22C55E),
    GameCategory.board => const Color(0xFFD89B51),
    GameCategory.cards => const Color(0xFFE274D5),
    GameCategory.action => const Color(0xFFF43F5E),
    GameCategory.strategy => const Color(0xFF61A8FF),
    GameCategory.sports => const Color(0xFF49DCA2),
    GameCategory.racing => const Color(0xFFFFCB59),
    GameCategory.adventure => const Color(0xFFBA8BFF),
    GameCategory.rhythm => const Color(0xFFF084C8),
  };
}
