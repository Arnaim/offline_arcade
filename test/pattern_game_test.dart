import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/pattern/pattern_game.dart';

void main() {
  group('PatternGame generation', () {
    test('options are always distinct and contain the answer', () {
      final game = PatternGame(random: Random(1));
      for (var level = 1; level <= 12; level++) {
        game.level = level;
        for (var i = 0; i < 40; i++) {
          final q = game.generate();
          expect(q.options.length, 4, reason: 'level $level');
          expect(q.options.toSet().length, 4, reason: 'level $level');
          expect(q.answerIndex, inInclusiveRange(0, 3));
          expect(q.sequence, isNotEmpty);
        }
      }
    });

    test('the answer follows the generated rule', () {
      final game = PatternGame(random: Random(2));
      for (var level = 1; level <= 12; level++) {
        game.level = level;
        for (var i = 0; i < 30; i++) {
          final q = game.generate();
          final seq = q.sequence;
          final answer = q.answer;
          final last = seq.last;
          // Whatever the rule, the answer must never equal the last item
          // (otherwise "what comes next" would be trivially wrong).
          expect(answer, isNot(last));
          // Numeric rules: answer must be the next number in the series.
          if (last.number != null && answer.number != null) {
            final diffs = <int>{};
            for (var i = 1; i < seq.length; i++) {
              diffs.add(seq[i].number! - seq[i - 1].number!);
            }
            if (diffs.length == 1) {
              // Arithmetic progression: exact next term.
              expect(answer.number, last.number! + diffs.first);
            } else {
              // Growing rule (e.g. squares): must keep increasing.
              expect(answer.number!, greaterThan(last.number!));
            }
          }
        }
      }
    });

    test('sequence items for one question share their base identity', () {
      final game = PatternGame(random: Random(3));
      game.level = 6;
      for (var i = 0; i < 50; i++) {
        final q = game.generate();
        final base = q.sequence.first;
        // Rotation/size rules keep shape+color constant across the sequence.
        if (base.rotationDeg != 0 || base.size != 1) {
          for (final item in q.sequence) {
            expect(item.shape, base.shape);
            expect(item.colorIndex, base.colorIndex);
          }
        }
      }
    });
  });

  group('PatternGame play', () {
    test('correct answers score, level up and extend the streak', () {
      final game = PatternGame(random: Random(4));
      game.generate();
      final level0 = game.level;
      game.answer(game.current!.answerIndex);
      expect(game.streak, 1);
      expect(game.correct, 1);
      expect(game.level, greaterThanOrEqualTo(level0));
    });

    test('wrong answers cost lives and end at zero', () {
      final game = PatternGame(random: Random(5));
      game.generate();
      for (var i = 0; i < 3; i++) {
        final wrong = game.current!.answerIndex == 0 ? 1 : 0;
        game.answer(wrong);
        expect(game.streak, 0);
      }
      expect(game.lives, 0);
      expect(game.finished, isTrue);
      expect(game.answer(0), PatternAnswerResult.ignored);
    });

    test('level rises every two correct answers', () {
      final game = PatternGame(random: Random(6));
      game.generate();
      game.answer(game.current!.answerIndex);
      game.answer(game.current!.answerIndex);
      expect(game.level, 2);
    });
  });
}