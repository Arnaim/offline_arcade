import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../games/game_registry.dart';
import '../models/game_definition.dart';

/// Index of [game] in the central registry, or `-1` if not registered.
int gameIndex(GameDefinition game) {
  for (var i = 0; i < gameRegistry.length; i++) {
    if (gameRegistry[i].id == game.id) return i;
  }
  return -1;
}

/// Signature accent color for [game]: one vivid hue per game, derived from
/// its registry index and tweaked per theme brightness for contrast.
Color gameAccentFor(GameDefinition game, {required bool isDark}) {
  final index = gameIndex(game);
  // Unregistered games (e.g. in tests) fall back to the brand violet.
  if (index < 0) return const Color(0xFF7C4DFF);
  final base = AppColors.accentFor(index);
  return isDark ? Color.lerp(base, Colors.white, 0.12)! : Color.lerp(base, Colors.black, 0.35)!;
}
