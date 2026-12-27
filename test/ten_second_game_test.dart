import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/widgets/shape_glyph.dart';
import 'package:offline_games/games/ten_second/ten_second_game.dart';

void main() {
  group('TenSecondGame challenge generation', () {
    test('every challenge type generates a consistent spec', () {
      final game = TenSecondGame(random: Random(1));
      final seen = <ChallengeType>{};
      for (var round = 1; round <= 24 && seen.length < ChallengeType.values.length; round++) {
        game.round = round;
        for (var i = 0; i < 10; i++) {
          final spec = game.generateChallenge();
          seen.add(spec.type);
          switch (spec.type) {
            case ChallengeType.tapCircles:
              expect(spec.positions!.length, spec.targetCount);
              for (final p in spec.positions!) {
                expect(p.dx, inInclusiveRange(0.08, 0.92));
                expect(p.dy, inInclusiveRange(0.08, 0.92));
              }
            case ChallengeType.reverseOrder:
            case ChallengeType.numberOrder:
              expect(spec.order!.length, spec.targetCount);
              expect(
                [...spec.order!]..sort(),
                List.generate(spec.order!.length, (i) => i + 1),
              );
            case ChallengeType.memoryGrid:
              final cells = spec.gridSize! * spec.gridSize!;
              expect(spec.pattern!.length, spec.targetCount);
              expect(spec.pattern!.toSet().length, spec.pattern!.length);
              for (final i in spec.pattern!) {
                expect(i, inInclusiveRange(0, cells - 1));
              }
            case ChallengeType.oddOneOut:
              expect(spec.oddIndex, inInclusiveRange(0, spec.gridSize! * spec.gridSize! - 1));
              expect(spec.oddShade, inInclusiveRange(0.22, 0.45));
            case ChallengeType.tapShape:
              expect(spec.shapes!.length, spec.totalItems);
              expect(
                spec.shapes!.where((s) => s == GlyphShape.circle).length,
                spec.targetCount,
              );
            case ChallengeType.countTriangles:
            case ChallengeType.countObjects:
              expect(spec.shapes!.length, spec.totalItems);
              expect(
                spec.shapes!.where((s) => s == (spec.type == ChallengeType.countTriangles ? GlyphShape.triangle : GlyphShape.circle)).length,
                spec.answer,
              );
              expect(spec.answer, greaterThan(0));
            case ChallengeType.smallerNumber:
            case ChallengeType.largerNumber:
              expect(spec.pairs!.length, spec.targetCount);
              for (final (a, b) in spec.pairs!) {
                expect(a, isNot(b));
              }
            case ChallengeType.movingTarget:
              expect(spec.targetCount, 5);
          }
        }
      }
      expect(seen.length, ChallengeType.values.length,
          reason: 'all challenge types should be reachable');
    });

    test('difficulty scales with rounds', () {
      final game = TenSecondGame(random: Random(2));
      game.round = 1;
      final easy = game.generateChallenge();
      game.round = 6;
      final hard = game.generateChallenge();
      // More targets at higher rounds for the same type.
      if (easy.type == hard.type) {
        final easyCount = easy.targetCount ?? 0;
        final hardCount = hard.targetCount ?? 0;
        expect(hardCount, greaterThanOrEqualTo(easyCount));
      }
    });
  });

  group('TenSecondGame scoring', () {
    test('completing a round adds base points plus time bonus', () {
      final game = TenSecondGame(random: Random(3));
      final scoreBefore = game.score;
      final roundBefore = game.round;
      game.completeRound(7000);
      expect(game.score, scoreBefore + 100 + 35);
      expect(game.round, roundBefore + 1);
      expect(game.lives, TenSecondGame.maxLives);
    });

    test('failing a round costs a life and ends at zero', () {
      final game = TenSecondGame(random: Random(4));
      game.failRound();
      expect(game.lives, 2);
      game.failRound();
      expect(game.lives, 1);
      expect(game.finished, isFalse);
      game.failRound();
      expect(game.lives, 0);
      expect(game.finished, isTrue);
    });

    test('bonus points scale with remaining time', () {
      expect(TenSecondGame.bonusForRemaining(10000), 50);
      expect(TenSecondGame.bonusForRemaining(999), 0);
    });
  });
}