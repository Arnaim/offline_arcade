import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/color_match/color_match_game.dart';

void main() {
  group('ColorMatchQuestion', () {
    test('answer follows the rule', () {
      const question = ColorMatchQuestion(
        word: ColorName.red,
        ink: ColorName.blue,
        rule: ColorMatchRule.ink,
      );
      expect(question.answer, ColorName.blue);

      const byWord = ColorMatchQuestion(
        word: ColorName.red,
        ink: ColorName.blue,
        rule: ColorMatchRule.word,
      );
      expect(byWord.answer, ColorName.red);
    });
  });

  group('ColorMatchGame', () {
    test('generates valid questions', () {
      final game = ColorMatchGame(random: Random(1));
      for (var i = 0; i < 100; i++) {
        final q = game.nextQuestion();
        expect(ColorName.values, contains(q.word));
        expect(ColorName.values, contains(q.ink));
        expect(q.answer, isNotNull);
      }
    });

    test('scoring grows with combo and resets on a wrong answer', () {
      final game = ColorMatchGame(random: Random(2));
      game.nextQuestion();
      final first = game.answer(game.current!.answer);
      expect(first, ColorMatchGame.pointsFor(1));
      final second = game.answer(game.current!.answer);
      expect(second, ColorMatchGame.pointsFor(2));
      expect(game.combo, 2);

      final wrongPick = ColorName.values
          .firstWhere((c) => c != game.current!.answer);
      expect(game.answer(wrongPick), 0);
      expect(game.combo, 0);
      expect(game.remainingMs, game.sessionMs - 2000);
    });

    test('session ends when time runs out', () {
      final game = ColorMatchGame(sessionMs: 500, random: Random(3));
      game.nextQuestion();
      game.tick(100);
      expect(game.finished, isFalse);
      game.tick(400);
      expect(game.finished, isTrue);
      expect(game.remainingMs, 0);
    });

    test('tracks accuracy', () {
      final game = ColorMatchGame(random: Random(4));
      game.nextQuestion();
      game.answer(game.current!.answer);
      game.answer(ColorName.values.firstWhere(
        (c) => c != game.current!.answer,
      ));
      expect(game.accuracy, closeTo(0.5, 0.001));
    });
  });
}