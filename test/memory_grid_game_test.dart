import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/memory_grid/memory_grid_game.dart';

void main() {
  group('MemoryGridGame difficulty', () {
    test('grid grows 3×3 → 4×4 → 5×5', () {
      expect(MemoryGridGame.gridSizeFor(1), 3);
      expect(MemoryGridGame.gridSizeFor(2), 3);
      expect(MemoryGridGame.gridSizeFor(3), 4);
      expect(MemoryGridGame.gridSizeFor(4), 4);
      expect(MemoryGridGame.gridSizeFor(5), 5);
      expect(MemoryGridGame.gridSizeFor(10), 5); // capped
    });

    test('highlight count grows with level but never fills the grid', () {
      for (var level = 1; level <= 20; level++) {
        final count = MemoryGridGame.highlightCountFor(level);
        expect(count, greaterThanOrEqualTo(3));
        expect(count, lessThan(MemoryGridGame.cellCountFor(level)));
      }
    });

    test('display duration shrinks as levels rise', () {
      expect(
        MemoryGridGame.displayDurationFor(2).inMilliseconds,
        lessThan(MemoryGridGame.displayDurationFor(1).inMilliseconds),
      );
      // Never becomes too short to read.
      expect(
        MemoryGridGame.displayDurationFor(20).inMilliseconds,
        greaterThanOrEqualTo(700),
      );
    });
  });

  group('MemoryGridGame play', () {
    test('generates a distinct pattern within bounds', () {
      final game = MemoryGridGame(random: Random(1));
      game.startLevel();
      final pattern = game.pattern;
      expect(pattern.toSet().length, pattern.length);
      for (final i in pattern) {
        expect(i, inInclusiveRange(0, MemoryGridGame.cellCountFor(1) - 1));
      }
      expect(pattern.length, MemoryGridGame.highlightCountFor(1));
      expect(game.phase, MemoryGridPhase.showing);
    });

    test('taps are ignored while the pattern is showing', () {
      final game = MemoryGridGame(random: Random(2));
      game.startLevel();
      final result = game.tap(0);
      expect(result, MemoryGridTapResult.ignored);
    });

    test('reproducing the pattern completes the level and scores', () {
      final game = MemoryGridGame(random: Random(3));
      game.startLevel();
      game.beginInput();
      final scoreBefore = game.score;
      for (final i in game.pattern) {
        final result = game.tap(i);
        expect(result, isNot(MemoryGridTapResult.wrong));
      }
      expect(game.revealed.length, game.pattern.length);
      expect(game.score, scoreBefore + MemoryGridGame.scoreForLevel(1));
    });

    test('a wrong tap fails the run', () {
      final game = MemoryGridGame(random: Random(4));
      game.startLevel();
      game.beginInput();
      final bad = List.generate(
        MemoryGridGame.cellCountFor(1),
        (i) => i,
      ).firstWhere((i) => !game.pattern.contains(i));
      final result = game.tap(bad);
      expect(result, MemoryGridTapResult.wrong);
      expect(game.failed, isTrue);
      expect(game.phase, MemoryGridPhase.done);
    });

    test('advance increases the level and starts a fresh level', () {
      final game = MemoryGridGame(random: Random(5));
      game.startLevel();
      final level1 = game.level;
      game.advance();
      expect(game.level, level1 + 1);
      expect(game.revealed, isEmpty);
      expect(game.phase, MemoryGridPhase.showing);
    });
  });
}