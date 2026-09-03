import 'package:flutter/material.dart';

/// Central color constants.
///
/// Keep this list short and restrained. Screens should prefer
/// `Theme.of(context).colorScheme` tokens; these constants cover the few
/// shared semantic colors used across games.
abstract final class AppColors {
  /// Calm indigo used as the Material 3 seed for both themes.
  static const Color seed = Color(0xFF5B67E0);

  /// Dark theme scaffold background.
  static const Color darkBackground = Color(0xFF12101C);

  /// Light theme scaffold background.
  static const Color lightBackground = Color(0xFFF7F7FB);

  /// Feedback color for correct answers / success.
  static const Color correct = Color(0xFF2E9E6B);

  /// Feedback color for wrong answers / errors.
  static const Color wrong = Color(0xFFD9534F);

  /// Feedback color for neutral highlights (e.g. the reaction "waiting" state).
  static const Color waiting = Color(0xFFB58B3E);
}