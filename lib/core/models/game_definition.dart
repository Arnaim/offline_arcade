import 'package:flutter/material.dart';

/// Broad bucket a game belongs to, used for browsing on the home screen.
enum GameCategory {
  reflex('Reflex', Icons.bolt),
  memory('Memory', Icons.psychology),
  numbers('Numbers', Icons.calculate),
  logic('Logic', Icons.extension),
  focus('Focus', Icons.center_focus_strong),
  board('Board', Icons.grid_on),
  cards('Cards', Icons.style),
  action('Action', Icons.sports_esports),
  strategy('Strategy', Icons.psychology),
  sports('Sports', Icons.sports_soccer),
  racing('Racing', Icons.directions_car),
  adventure('Adventure', Icons.explore),
  rhythm('Rhythm', Icons.music_note);

  const GameCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Starting difficulty shown on game cards.
enum GameDifficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard'),
  expert('Expert');

  const GameDifficulty(this.label);

  final String label;
}

/// Static description of one game in the collection.
///
/// The home screen builds all cards from the central registry
/// ([gameRegistry]) rather than hand-wiring each game.
class GameDefinition {
  const GameDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.category,
    required this.difficulty,
    required this.instruction,
    required this.builder,
    this.bestIsLower = false,
  });

  /// Stable identifier used as the persistence key.
  final String id;

  final String title;
  final String description;
  final IconData icon;
  final GameCategory category;
  final GameDifficulty difficulty;

  /// One-line instruction shown before a session starts.
  final String instruction;

  /// Builds the game screen.
  final WidgetBuilder builder;

  /// Whether a lower stored value is better (e.g. reaction time in ms).
  final bool bestIsLower;

  /// Formats a stored best value for display, e.g. `218 ms`.
  String formatBest(int value) => bestIsLower ? '$value ms' : '$value';
}