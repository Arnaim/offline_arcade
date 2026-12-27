import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/widgets/shape_glyph.dart';

/// The eleven rotating mini-challenges.
enum ChallengeType {
  tapCircles,
  numberOrder,
  memoryGrid,
  oddOneOut,
  tapShape,
  countObjects,
  largerNumber,
  movingTarget,
  reverseOrder,
  smallerNumber,
  countTriangles,
}

/// Everything the UI needs to render one 10-second round.
class ChallengeSpec {
  const ChallengeSpec({
    required this.type,
    required this.instruction,
    this.targetCount,
    this.positions,
    this.gridSize,
    this.pattern,
    this.order,
    this.oddIndex,
    this.oddShade,
    this.answer,
    this.pairs,
    this.shapes,
    this.totalItems,
  });

  final ChallengeType type;

  /// Instruction shown before the round starts.
  final String instruction;

  /// How many actions complete the round (taps, pairs, ...).
  final int? targetCount;

  /// Relative positions (0..1) for scattered targets.
  final List<Offset>? positions;

  /// Grid side for grid-based challenges.
  final int? gridSize;

  /// Highlighted cell indices (memoryGrid).
  final List<int>? pattern;

  /// Tile values in tap order (numberOrder).
  final List<int>? order;

  /// Index of the odd item (oddOneOut).
  final int? oddIndex;

  /// Opacity of the odd item (oddOneOut).
  final double? oddShade;

  /// Correct answer count (countObjects).
  final int? answer;

  /// Number pairs for "tap the larger" (largerNumber).
  final List<(int, int)>? pairs;

  /// Shape mix (tapShape).
  final List<GlyphShape>? shapes;

  /// Total items in a mixed grid (countObjects, tapShape).
  final int? totalItems;
}

/// Pure Ten Second Challenge logic: random 10-second rounds, lives, score.
class TenSecondGame {
  TenSecondGame({Random? random}) : _random = random ?? Random();

  static const int roundSeconds = 10;
  static const int maxLives = 3;

  final Random _random;

  int round = 1;
  int score = 0;
  int combo = 0;
  int bestCombo = 0;
  void resetCombo() { combo = 0; bestCombo = 0; }
  int lives = maxLives;
  bool finished = false;
  ChallengeSpec? current;

  /// Bonus points for finishing with time to spare.
  static int bonusForRemaining(int remainingMs) =>
      (remainingMs / 1000).floor() * 5;

  /// Base points for completing a round.
  static int basePoints() => 100;

  ChallengeSpec generateChallenge() {
    final choices = ChallengeType.values.where((t) => t != current?.type).toList();
    final type = choices[_random.nextInt(choices.length)];
    current = _build(type);
    return current!;
  }

  ChallengeSpec _build(ChallengeType type) {
    switch (type) {
      case ChallengeType.tapCircles:
        final count = min(5 + (round - 1) ~/ 2, 9);
        return ChallengeSpec(
          type: type,
          instruction: 'Tap all $count circles',
          targetCount: count,
          positions: _scatteredPositions(count),
        );
      case ChallengeType.reverseOrder:
      case ChallengeType.numberOrder:
        final count = min(5 + (round - 1) ~/ 2, 9);
        final order = List<int>.generate(count, (i) => i + 1)
          ..shuffle(_random);
        return ChallengeSpec(
          type: type,
          instruction: type == ChallengeType.reverseOrder ? 'Tap numbers $count → 1 in reverse order' : 'Tap the numbers 1 → $count in order',
          targetCount: count,
          order: order,
        );
      case ChallengeType.memoryGrid:
        final gridSize = round >= 4 ? 4 : 3;
        final cells = gridSize * gridSize;
        final showCount = min(4 + (round - 1) ~/ 3, cells - 1);
        final indices = List<int>.generate(cells, (i) => i)
          ..shuffle(_random);
        return ChallengeSpec(
          type: type,
          instruction: 'Remember the highlighted cells',
          gridSize: gridSize,
          targetCount: showCount,
          pattern: indices.take(showCount).toList(),
        );
      case ChallengeType.oddOneOut:
        final gridSize = round >= 3 ? 4 : 3;
        final cells = gridSize * gridSize;
        return ChallengeSpec(
          type: type,
          instruction: 'Find the odd one out',
          gridSize: gridSize,
          targetCount: 1,
          oddIndex: _random.nextInt(cells),
          oddShade: (0.45 - min(0.2, (round - 1) * 0.04)).clamp(0.22, 0.45),
        );
      case ChallengeType.tapShape:
        final circles = min(4 + round ~/ 2, 7);
        final total = 9;
        final shapes = <GlyphShape>[
          for (var i = 0; i < circles; i++) GlyphShape.circle,
          for (var i = circles; i < total; i++)
            _random.nextBool() ? GlyphShape.square : GlyphShape.triangle,
        ]..shuffle(_random);
        return ChallengeSpec(
          type: type,
          instruction: 'Tap only the circles',
          targetCount: circles,
          totalItems: total,
          shapes: shapes,
        );
      case ChallengeType.countTriangles:
      case ChallengeType.countObjects:
        final total = 5 + round % 5;
        final answer = min(total - 1, 2 + round % 4);
        final target = type == ChallengeType.countTriangles ? GlyphShape.triangle : GlyphShape.circle;
        final shapes = <GlyphShape>[
          for (var i = 0; i < answer; i++) target,
          for (var i = answer; i < total; i++)
            _random.nextBool() ? GlyphShape.square : (target == GlyphShape.circle ? GlyphShape.triangle : GlyphShape.circle),
        ]..shuffle(_random);
        return ChallengeSpec(
          type: type,
          instruction: type == ChallengeType.countTriangles ? 'How many triangles?' : 'How many circles?',
          totalItems: total,
          answer: answer,
          shapes: shapes,
        );
      case ChallengeType.smallerNumber:
      case ChallengeType.largerNumber:
        final pairs = min(2 + (round - 1) ~/ 2, 5);
        return ChallengeSpec(
          type: type,
          instruction: type == ChallengeType.smallerNumber ? 'Tap the smaller number ×$pairs' : 'Tap the larger number ×$pairs',
          targetCount: pairs,
          pairs: List.generate(pairs, (_) {
            final a = 10 + _random.nextInt(90);
            var b = 10 + _random.nextInt(90);
            while (b == a) {
              b = 10 + _random.nextInt(90);
            }
            return (a, b);
          }),
        );
      case ChallengeType.movingTarget:
        return ChallengeSpec(
          type: type,
          instruction: 'Tap the moving dot 5 times',
          targetCount: 5,
        );
    }
  }

  /// Scatters [count] points on a 3×3 candidate grid with light jitter so
  /// targets never overlap.
  List<Offset> _scatteredPositions(int count) {
    final candidates = <Offset>[];
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        candidates.add(Offset((c + 0.5) / 3, (r + 0.5) / 3));
      }
    }
    candidates.shuffle(_random);
    return [
      for (var i = 0; i < count; i++)
        Offset(
          (candidates[i].dx + (_random.nextDouble() * 2 - 1) * 0.04)
              .clamp(0.08, 0.92),
          (candidates[i].dy + (_random.nextDouble() * 2 - 1) * 0.04)
              .clamp(0.08, 0.92),
        ),
    ];
  }

  /// Awards points for completing a round and advances.
  void completeRound(int remainingMs) {
    if (finished) return;
    combo++;
    bestCombo = max(combo, bestCombo);
    score += basePoints() + bonusForRemaining(remainingMs);
    round++;
  }

  void failRound() {
    if (finished) return;
    combo = 0;
    lives--;
    if (lives <= 0) {
      finished = true;
    } else {
      round++;
    }
  }
}