import 'package:flutter/material.dart';

/// Central color constants.
///
/// Screens should prefer `Theme.of(context).colorScheme` tokens for UI
/// chrome; these constants carry the brand seed, per-game accent palette and
/// the shared semantic feedback colors used across games.
abstract final class AppColors {
  /// Punchy violet used as the Material 3 seed for both themes.
  static const Color seed = Color(0xFF7C4DFF);

  /// Dark theme scaffold background.
  static const Color darkBackground = Color(0xFF14101F);

  /// Light theme scaffold background.
  static const Color lightBackground = Color(0xFFFDF8FF);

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
  ];

  /// Accent for a game at [index] in the registry (wraps safely).
  static Color accentFor(int index) => gameAccents[index % gameAccents.length];

  /// Category accent colors, aligned by index with [GameCategory.values]
  /// (reflex, memory, numbers, logic, focus).
  static const List<Color> categoryAccents = [
    Color(0xFFF97316), // Reflex  — orange
    Color(0xFF8B5CF6), // Memory  — violet
    Color(0xFFEC4899), // Numbers — pink
    Color(0xFF06B6D4), // Logic   — cyan
    Color(0xFF22C55E), // Focus   — green
  ];
}
