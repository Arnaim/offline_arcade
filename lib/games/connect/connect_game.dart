import 'dart:math';

import 'package:flutter/material.dart';

class ConnectNode {
  const ConnectNode({required this.number, required this.x, required this.y});

  final int number;

  /// Relative position within the play area, 0..1.
  final double x;
  final double y;
}

enum ConnectTapResult { ignored, correct, roundComplete, wrong, lost }

/// Pure Connect logic: tap numbered nodes 1 → 2 → 3 → … in sequence.
class ConnectGame {
  ConnectGame({Random? random}) : _random = random ?? Random();

  final Random _random;

  int round = 1;
  int mistakes = 0;
  int nextTarget = 1;
  int score = 0;
  bool finished = false;
  List<ConnectNode> nodes = [];
  List<ConnectNode> obstacles = [];
  ConnectNode? alternate;

  static const _maxMistakesPerRound = 3;

  static int nodeCountFor(int round) => min(4 + (round - 1) * 2, 12);

  /// Score for finishing a round, shrinking with mistakes.
  static int roundScore(int round, int mistakes) =>
      max(0, 100 * round - mistakes * 25);

  /// Places nodes on a shuffled 4×4 candidate grid with light jitter, so
  /// layouts are varied yet never overlap.
  void generate() {
    const columns = 4;
    const rows = 4;
    final candidates = <Offset>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < columns; c++) {
        candidates.add(Offset((c + 0.5) / columns, (r + 0.5) / rows));
      }
    }
    candidates.shuffle(_random);

    final count = nodeCountFor(round);
    nodes = [];
    for (var i = 0; i < count; i++) {
      final p = candidates[i];
      final jx = (_random.nextDouble() * 2 - 1) * 0.03;
      final jy = (_random.nextDouble() * 2 - 1) * 0.03;
      nodes.add(ConnectNode(
        number: i + 1,
        x: (p.dx + jx).clamp(0.06, 0.94),
        y: (p.dy + jy).clamp(0.06, 0.94),
      ));
    }
    obstacles = round < 3 ? [] : [for (final p in candidates.skip(count).take(2)) ConnectNode(number: 0, x: p.dx, y: p.dy)];
    alternate = null;
    if (round >= 4 && count + 2 < candidates.length) {
      final p = candidates[count + 2];
      alternate = ConnectNode(number: 2, x: p.dx, y: p.dy);
    }
    nextTarget = 1;
    mistakes = 0;
  }

  ConnectTapResult tap(int nodeNumber, {bool useAlternate = false}) {
    if (finished || (nodeNumber >= 1 && nodeNumber < nextTarget)) return ConnectTapResult.ignored;
    if (useAlternate && (alternate == null || alternate!.number != nextTarget)) return ConnectTapResult.ignored;
    if (nodeNumber == nextTarget) {
      if (alternate?.number == nodeNumber) {
        if (useAlternate) nodes[nodeNumber - 1] = alternate!;
        alternate = null;
      }
      nextTarget++;
      if (nextTarget > nodes.length) {
        score += roundScore(round, mistakes);
        round++;
        generate();
        return ConnectTapResult.roundComplete;
      }
      return ConnectTapResult.correct;
    }
    mistakes++;
    if (mistakes >= _maxMistakesPerRound) {
      finished = true;
      return ConnectTapResult.lost;
    }
    return ConnectTapResult.wrong;
  }
}