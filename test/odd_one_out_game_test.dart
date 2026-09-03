import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/odd_one_out/odd_one_out_game.dart';

void main() {
  group('OddOneOutGame generation', () {
    test('grid size grows 2→3→4→5 and caps at 5×5', () {
      expect(OddOneOutGame.gridSizeFor(1), 2);
      expect(OddOneOutGame.gridSizeFor(2), 2);
      expect(OddOneOutGame.gridSizeFor(3), 3);
      expect(OddOneOutGame.gridSizeFor(4), 3);
      expect(OddOneOutGame.gridSizeFor(5), 4);
      expect(OddOneOutGame.gridSizeFor(6), 4);
      expect(OddOneOutGame.gridSizeFor(7), 5);
      expect(OddOneOutGame.gridSizeFor(20), 5);
    });

    test('subtlety stays within visible-but-challenging bounds', () {
      final game = OddOneOutGame(random: Random(1));
      expect(game.subtlety, 1.0);
      for (var level = 1; level <= 30; level++) {
        game.level = level;
        expect(game.subtlety, inInclusiveRange(0.25, 1.0));
      }
    });

    test('exactly one item differs, in exactly the chosen property', () {
      final game = OddOneOutGame(random: Random(2));
      for (var i = 0; i < 200; i++) {
        game.generate();
        expect(game.oddIndex, inInclusiveRange(0, game.items.length - 1));
        final base = game.items.firstWhere(
          (s) => game.items.indexOf(s) != game.oddIndex,
        );
        final odd = game.items[game.oddIndex];
        switch (game.type) {
          case OddType.shape:
            expect(odd.shape, isNot(base.shape));
            expect(odd.scale, base.scale);
            expect(odd.opacity, base.opacity);
          case OddType.size:
            expect(odd.scale, isNot(base.scale));
            expect(odd.scale, lessThan(1));
            // Never impossible: difference stays >= ~22%.
            expect(base.scale - odd.scale, greaterThanOrEqualTo(0.20));
          case OddType.rotation:
            expect(odd.rotationDeg, isNot(base.rotationDeg));
            expect(odd.rotationDeg, greaterThanOrEqualTo(15));
          case OddType.shade:
            expect(odd.opacity, isNot(base.opacity));
            expect(base.opacity - odd.opacity, greaterThanOrEqualTo(0.15));
          case OddType.number:
            expect(odd.digit, isNot(base.digit));
          case OddType.pattern:
            expect(odd.split, isTrue);
            expect(base.split, isFalse);
        }
      }
    });
  });

  group('OddOneOutGame play', () {
    test('tapping the odd one scores and advances the level', () {
      final game = OddOneOutGame(random: Random(3));
      game.generate();
      final level = game.level;
      final score = game.score;
      expect(game.tap(game.oddIndex), OddTapResult.correct);
      expect(game.level, level + 1);
      expect(game.score, score + 100 * level);
      expect(game.items.length, OddOneOutGame.gridSizeFor(level + 1) * OddOneOutGame.gridSizeFor(level + 1));
    });

    test('wrong taps cost lives and lose at zero', () {
      final game = OddOneOutGame(random: Random(4));
      for (var i = 0; i < 3; i++) {
        game.generate();
        final wrong = game.oddIndex == 0 ? 1 : 0;
        expect(game.tap(wrong), OddTapResult.wrong);
      }
      expect(game.lives, 0);
      expect(game.finished, isTrue);
      expect(game.tap(0), OddTapResult.ignored);
    });
  });
}