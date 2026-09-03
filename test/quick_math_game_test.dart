import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/quick_math/quick_math_game.dart';

void main() {
  group('QuickMathGame question generation', () {
    test('every generated question has the correct answer', () {
      final game = QuickMathGame(random: Random(1));
      for (var i = 0; i < QuickMathGame.totalQuestions; i++) {
        final q = game.generate(i);
        switch (q.op) {
          case MathOp.add:
            expect(q.answer, q.a + q.b);
          case MathOp.sub:
            expect(q.answer, q.a - q.b);
          case MathOp.mul:
            expect(q.answer, q.a * q.b);
          case MathOp.div:
            expect(q.answer, q.a ~/ q.b);
            expect(q.a % q.b, 0);
        }
      }
    });

    test('options contain the answer and are unique and positive', () {
      final game = QuickMathGame(random: Random(2));
      for (var i = 0; i < QuickMathGame.totalQuestions; i++) {
        final q = game.generate(i);
        expect(q.options.length, 4);
        expect(q.options.toSet().length, 4);
        expect(q.options, contains(q.answer));
        for (final o in q.options) {
          expect(o, greaterThan(0));
        }
      }
    });

    test('difficulty bands progress from easy to division', () {
      expect(QuickMathGame.timeLimitFor(0), 12);
      expect(QuickMathGame.timeLimitFor(2), 12);
      expect(QuickMathGame.timeLimitFor(3), 9);
      expect(QuickMathGame.timeLimitFor(6), 7);
      expect(QuickMathGame.timeLimitFor(9), 7);
    });
  });

  group('QuickMathGame play', () {
    test('correct answers build score and streak', () {
      final game = QuickMathGame(random: Random(3));
      game.generate(0);
      game.answer(game.current!.answer);
      game.answer(game.current!.answer);
      expect(game.streak, 2);
      expect(game.score, QuickMathGame.pointsFor(1) + QuickMathGame.pointsFor(2));
      expect(game.correct, 2);
    });

    test('wrong answers reset the streak', () {
      final game = QuickMathGame(random: Random(4));
      game.generate(0);
      game.answer(game.current!.answer);
      final wrong = game.current!.options
          .firstWhere((o) => o != game.current!.answer);
      game.answer(wrong);
      expect(game.streak, 0);
      expect(game.bestStreak, 1);
    });

    test('finishes after ten questions with accuracy', () {
      final game = QuickMathGame(random: Random(5));
      game.generate(0);
      var answered = 0;
      while (!game.finished) {
        game.answer(game.current!.answer);
        answered++;
      }
      expect(answered, QuickMathGame.totalQuestions);
      expect(game.accuracy, 1.0);
      expect(game.bestStreak, QuickMathGame.totalQuestions);
    });
  });
}